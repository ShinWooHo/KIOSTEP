import 'package:material_ui/material_ui.dart';

import '../../core/voice_match.dart';
import '../../core/voice_service.dart';
import '../../data/extra_missions.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../widgets/practice_tone.dart';
import '../../widgets/step_kiosk.dart';
import 'passport_scanner.dart';

/// 공항 셀프 체크인 키오스크 연습.
///
/// 인천공항의 공용 셀프 체크인 키오스크 순서를 그대로 따른다.
/// 항공사 고르기 → 여권 스캔과 여권 정보 확인 → 예약된 항공편 고르기 → 위험물 안내 동의
/// → 자동 배정된 좌석 확인(체크인할 때 정해져 바꿀 수 없다) → 부칠 짐 수 → 탑승권(과 수하물 태그) 출력.
/// 표는 이미 샀으니 돈은 내지 않는다.
///
/// 항공편은 인천국제공항공사 여객편 운항현황 공공데이터를 서버가 받아 준 것으로,
/// 지금 체크인할 수 있는(출발 1시간 전이 아직 안 된) 오늘 편이다.
class AirportKiosk extends StatefulWidget {
  const AirportKiosk({super.key, this.repository});

  /// 테스트에서 가짜 서버를 넣을 때 쓴다.
  final MissionRepository? repository;

  @override
  State<AirportKiosk> createState() => _AirportKioskState();
}

/// 공항 키오스크 고유색과, 그 색을 옅게 푼 카드 바탕·테두리.
const _brandColor = Color(0xFF0B4F8A);
ToneColors _airportTone(BuildContext context) =>
    PracticePalette.of(context).brand(_brandColor);

/// 넓은 안내 상자 바탕. 파랑을 크림색에 풀면 회색빛이 돌아, 흰 바탕에 옅게 푼다.
final _softFill = Color.lerp(Colors.white, _brandColor, .07)!;

/// 잘못됐을 때의 글자·테두리(빨강보다 부드러운 벽돌색).
const _alert = Color(0xFF9A4A3C);

/// 자리 배치도: 고를 수 있는 자리 테두리, 고를 수 없는 자리(따뜻한 회색).
Color _seatBorder(BuildContext context) =>
    Color.lerp(_airportTone(context).border, _brandColor, .45)!;
const _takenFill = Color(0xFFEDEAE3);
const _takenBorder = Color(0xFFDDD8CE);

/// 연습용 승객(여권에서 읽은 것으로 한다).
const _surname = 'HONG';
const _givenName = 'GILDONG';

/// 여권 대신 예약을 찾는 방법. 실제 키오스크처럼 예약 확인증(e-티켓)의 번호를 누른다.
enum _Lookup { booking, eticket }

/// 전자항공권 번호는 앞 3자리(항공사 번호) 뒤에 줄표를 넣어 보여 준다.
String _eticketText(String digits) => digits.length <= 3
    ? digits
    : '${digits.substring(0, 3)}-${digits.substring(3)}';

/// 편명 앞 두 글자(항공사 코드)로 항공사 이름을 찾는다. 공공데이터에 이름이 없을 때 쓴다.
const _airlineNames = {
  'KE': '대한항공',
  'OZ': '아시아나항공',
  '7C': '제주항공',
  'LJ': '진에어',
  'TW': '티웨이항공',
  'BX': '에어부산',
  'RS': '에어서울',
  'ZE': '이스타항공',
  'YP': '에어프레미아',
};

/// 키오스크 화면 언어. 공공데이터의 lang 값(K 국문, E 영문, J 일문, C 중문) 순서와 같다.
const _langCodes = ['K', 'E', 'J', 'C'];
const _langNames = ['한국어', 'English', '日本語', '中文'];

/// 공공데이터에 다른 언어 이름이 없을 때(서버에 못 붙어 넣어 둔 목록을 쓸 때) 쓰는 항공사 이름.
const _airlineNamesIntl = {
  'KE': ['Korean Air', '大韓航空', '大韩航空'],
  'OZ': ['Asiana Airlines', 'アシアナ航空', '韩亚航空'],
  '7C': ['Jeju Air', 'チェジュ航空', '济州航空'],
  'LJ': ['Jin Air', 'ジンエアー', '真航空'],
  'TW': ["T'way Air", 'ティーウェイ航空', '德威航空'],
  'BX': ['Air Busan', 'エアプサン', '釜山航空'],
  'RS': ['Air Seoul', 'エアソウル', '首尔航空'],
  'ZE': ['Eastar Jet', 'イースター航空', '易斯达航空'],
  'YP': ['Air Premia', 'エアプレミア', '普瑞米亚航空'],
};

/// 넣어 둔 목록의 목적지 이름(영·일·중).
const _destinationsIntl = {
  '도쿄/나리타': ['Tokyo/Narita', '東京/成田', '东京/成田'],
  '오사카/간사이': ['Osaka/Kansai', '大阪/関西', '大阪/关西'],
  '후쿠오카': ['Fukuoka', '福岡', '福冈'],
  '방콕': ['Bangkok', 'バンコク', '曼谷'],
  '다낭': ['Da Nang', 'ダナン', '岘港'],
  '뉴욕': ['New York', 'ニューヨーク', '纽约'],
};

String _codeOf(Flight f) => f.flightId.length >= 2
    ? f.flightId.substring(0, 2).toUpperCase()
    : f.flightId;

String _airlineOf(Flight f) => f.airline.isNotEmpty
    ? f.airline
    : (_airlineNames[_codeOf(f)] ?? _codeOf(f));

class _AirportKioskState extends State<AirportKiosk> with StepKiosk {
  static const _labels = ['항공사', '본인 확인', '항공편', '좌석', '수하물', '탑승권'];
  static const _color = _brandColor;

  /// 자리 배치: 21~28번 줄, 한 줄은 A B C | 통로 | D E F. 24번 줄 뒤가 비상구다.
  static const _firstRow = 21;
  static const _rowCount = 8;
  static const _exitAfterRow = 24;
  static const _cols = ['A', 'B', 'C', 'D', 'E', 'F'];

  final CheckIn _c = CheckIn();

  /// 국문으로 받은 오늘 출발편. 미션 채점과 말로 하기는 늘 이 목록으로 한다.
  List<Flight>? _flights;

  /// 화면 언어(0 한국어, 1 English, 2 日本語, 3 中文). 실제 키오스크처럼 화면 글자가 모두 바뀐다.
  int _lang = 0;

  /// 언어별로 받은 출발편(편명 → 그 언어 이름이 든 편).
  final Map<int, Map<String, Flight>> _intl = {};

  /// 고른 항공사 코드(KE, OZ ...).
  String? _code;
  bool _scanning = false;
  bool _scanned = false;

  /// 여권 대신 번호로 예약을 찾는 중이면 그 방법. null이면 여권 스캔 화면이다.
  _Lookup? _lookup;

  /// 손님(HONG GILDONG)이 들고 온 예약 확인증의 번호.
  /// 서버 미션이면 미션이 정한 번호, 아니면 항공사를 고를 때마다 새로 만든다.
  AirportBooking _booking =
      currentMission.value?.airportGoal?.booking ?? AirportBooking.random();
  String get _bookingRef => _booking.bookingRef;
  String get _eticketNo => _booking.eticketNo;

  /// 지금까지 누른 번호.
  String _typed = '';

  /// 누른 번호로 예약을 못 찾았는지.
  bool _notFound = false;

  /// 항공편을 고른 뒤 위험물 안내를 보여 주는 중인지.
  bool _showDanger = false;

  /// 키오스크가 처음 배정해 준 자리.
  String? _assigned;

  /// 다른 자리를 눌러, 자리를 바꿀 수 없다는 안내를 크게 보여 주는 중인지.
  bool _seatNotice = false;
  bool _printing = false;
  MissionGrade? _grade;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var flights = await (widget.repository ?? MissionRepository())
        .fetchFlights();
    // 미션의 항공편이 오늘 목록에 없으면(앱에 넣어 둔 미션을 할 때) 목록에 더해 고를 수 있게 한다.
    final goal = currentMission.value?.airportGoal;
    if (goal != null && !flights.any((f) => f.flightId == goal.flightId)) {
      Flight? known;
      for (final f in builtinFlights) {
        if (f.flightId == goal.flightId) known = f;
      }
      // 맨 뒤에 붙여, 항공사 단추 순서(서버가 정한 고정 순서)가 미션 때문에 바뀌지 않게 한다.
      flights = [
        ...flights,
        goal.flight ??
            known ??
            Flight(goal.flightId, '', goal.destination, '12:00'),
      ];
    }
    if (mounted) setState(() => _flights = flights);
  }

  /// 화면 언어를 바꾼다. 그 언어의 목적지·항공사 이름을 서버(공공데이터)에서 받아 온다.
  Future<void> _setLang(int i) async {
    // 실제 키오스크처럼 읽어 주는 소리와 알아듣는 말도 그 언어로 바꾼다.
    voice.setLanguage(_voiceCodes[i]);
    setState(() => _lang = i);
    say(_t('한국어 화면이에요.', 'English selected.', '日本語を選択しました。', '已选择中文。'));
    if (i == 0 || _intl.containsKey(i)) return;
    final list = await (widget.repository ?? MissionRepository()).fetchFlights(
      lang: _langCodes[i],
    );
    if (!mounted) return;
    setState(
      () => _intl[i] = {
        for (final f in list)
          if (f.fromPublicData) f.flightId: f,
      },
    );
  }

  /// 지금 화면 언어의 글. 순서는 한국어, English, 日本語, 中文.
  String _t(String ko, String en, String ja, String zh) =>
      [ko, en, ja, zh][_lang];

  /// 화면 언어별 음성 언어(읽어 주기·알아듣기).
  static const _voiceCodes = ['ko', 'en', 'ja', 'zh'];

  /// 공항을 나가면 다른 키오스크는 다시 한국어로 듣고 읽는다.
  @override
  void leave() {
    voice.setLanguage('ko');
    super.leave();
  }

  @override
  void dispose() {
    voice.setLanguage('ko');
    super.dispose();
  }

  String get _readingText => _t(
    '여권을 읽고 있어요. 잠시만 기다려 주세요.',
    'Reading your passport. Please wait.',
    '旅券を読み取っています。少々お待ちください。',
    '正在读取护照，请稍候。',
  );

  String get _checkPassportText => _t(
    '여권 정보가 맞는지 확인해 주세요.',
    'Please check your passport details.',
    '旅券の情報をご確認ください。',
    '请确认护照信息。',
  );

  String get _printingText => _t(
    '탑승권을 뽑고 있어요. 잠시만 기다려 주세요.',
    'Printing your boarding pass. Please wait.',
    '搭乗券を印刷しています。少々お待ちください。',
    '正在打印登机牌，请稍候。',
  );

  String get _pickAirlineText => _t(
    '타실 항공사를 눌러 주세요.',
    'Please select your airline.',
    '航空会社を選んでください。',
    '请选择航空公司。',
  );

  String _bagsText(int n) => n == 0
      ? _t('부칠 짐이 없어요.', 'No checked bags.', '預け荷物はありません。', '无托运行李。')
      : _t('부칠 짐 $n개로 했어요.', '$n checked bag(s).', '預け荷物$n個です。', '托运行李$n件。');

  /// 알아들은 말을 견주기 좋게: 소문자로, 띄어쓰기·문장부호는 뺀다.
  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r"[\s.,!?'’\-·。、，！？「」]"), '');

  /// 지금 언어의 낱말 가운데 하나라도 들었는지. 순서는 한국어, English, 日本語, 中文.
  bool _heard(
    String heard,
    List<String> ko,
    List<String> en,
    List<String> ja,
    List<String> zh,
  ) {
    final text = _norm(heard);
    return [ko, en, ja, zh][_lang].any((w) => text.contains(_norm(w)));
  }

  /// "네·맞아요·동의" 같은 긍정의 말.
  bool _yes(String heard, [List<String> koMore = const []]) => _heard(
    heard,
    ['맞아', '맞습', '확인', '네', '다음', '동의', ...koMore],
    [
      'yes',
      'yeah',
      'yep',
      'agree',
      'confirm',
      'correct',
      'right',
      'ok',
      'next',
      'sure',
      'continue',
    ],
    ['はい', '同意', '確認', '次', '大丈夫', '合って', 'ok', 'オーケー'],
    ['是', '同意', '确认', '对', '好', '下一步', '可以', '没问题'],
  );

  /// 몇 개인지. 숫자가 먼저, 없으면 그 언어의 수 낱말.
  int? _count(String heard) {
    if (_lang == 0) return VoiceMatch.quantity(heard);
    final text = _norm(heard);
    final d = RegExp(r'\d+').firstMatch(text);
    if (d != null) return int.parse(d.group(0)!);
    const words = [
      <String, int>{},
      {'two': 2, 'couple': 2, 'one': 1, 'single': 1},
      {'二つ': 2, 'ふたつ': 2, '二個': 2, '一つ': 1, 'ひとつ': 1, '一個': 1},
      {'两件': 2, '两个': 2, '二件': 2, '一件': 1, '一个': 1},
    ];
    for (final e in words[_lang].entries) {
      if (text.contains(e.key)) return e.value;
    }
    return null;
  }

  /// 말한 항공사. 항공사 코드("KE")가 먼저, 없으면 그 언어의 항공사 이름.
  String? _airlineFrom(String heard) {
    final codes = _airlines.keys.toList();
    final upper = _norm(heard).toUpperCase();
    for (final code in codes) {
      if (upper.contains(code)) return code;
    }
    if (_lang == 0) {
      final i = VoiceMatch.bestName(heard, [
        for (final c in codes) _airlines[c]!,
      ]);
      return i < 0 ? null : codes[i];
    }
    final text = _norm(heard);
    for (final code in codes) {
      final name = _airlineText(code);
      // "Korean Air" 전체가 아니어도 "Korean", "Asiana"처럼 앞 낱말만 말해도 된다.
      final first = name.split(' ').first;
      if (text.contains(_norm(name)) ||
          (first.length >= 4 && text.contains(_norm(first)))) {
        return code;
      }
    }
    return null;
  }

  /// 말한 항공편. 편명("KE651"), 편명의 숫자("651"), 목적지 이름 순서로 찾는다.
  Flight? _flightFrom(String heard, List<Flight> flights) {
    final upper = _norm(heard).toUpperCase();
    for (final f in flights) {
      if (upper.contains(f.flightId.toUpperCase())) return f;
    }
    final numbers = {
      for (final m in RegExp(r'\d+').allMatches(upper)) m.group(0),
    };
    final byNumber = [
      for (final f in flights)
        if (numbers.contains(f.flightId.replaceAll(RegExp(r'\D'), ''))) f,
    ];
    if (byNumber.length == 1) return byNumber.first;
    final text = _norm(heard);
    for (final f in flights) {
      for (final part in _dest(f).split('/')) {
        if (part.isNotEmpty && text.contains(_norm(part))) return f;
      }
    }
    if (_lang == 0) {
      final i = VoiceMatch.bestName(heard, [
        for (final f in flights) f.destination.split('/').first,
      ]);
      if (i >= 0) return flights[i];
    }
    return null;
  }

  /// 지금 화면 언어의 목적지 이름.
  String _dest(Flight f) {
    if (_lang == 0) return f.destination;
    final intl = _intl[_lang]?[f.flightId]?.destination;
    if (intl != null && intl.isNotEmpty) return intl;
    return _destinationsIntl[f.destination]?[_lang - 1] ?? f.destination;
  }

  /// 지금 화면 언어의 항공사 이름.
  String _airlineText(String code) {
    if (_lang == 0) return _airlines[code] ?? code;
    for (final f in _intl[_lang]?.values ?? const <Flight>[]) {
      if (_codeOf(f) == code && f.airline.isNotEmpty) return f.airline;
    }
    return _airlineNamesIntl[code]?[_lang - 1] ?? _airlines[code] ?? code;
  }

  /// 지금 화면 언어의 자리 위치 이름.
  String _kindText(String seat) => switch (seatKind(seat)) {
    'window' => _t('창가 자리', 'Window', '窓側', '靠窗'),
    'aisle' => _t('통로 자리', 'Aisle', '通路側', '靠过道'),
    _ => _t('가운데 자리', 'Middle', '中央', '中间'),
  };

  /// 오늘 편이 있는 항공사들(코드 → 이름), 편이 이른 순서.
  Map<String, String> get _airlines => {
    for (final f in _flights ?? const <Flight>[]) _codeOf(f): _airlineOf(f),
  };

  List<Flight> get _myFlights => [
    for (final f in _flights ?? const <Flight>[])
      if (_codeOf(f) == _code) f,
  ];

  // ───────────── 단계별 동작 ─────────────

  void _pickAirline(String code) {
    final name = _airlineText(code);
    say(
      _t(
        '$name 체크인이에요. 여권을 스캐너에 올려 주세요.',
        '$name check-in. Please place your passport on the scanner.',
        '$nameのチェックインです。旅券をスキャナーに置いてください。',
        '$name值机。请将护照放在扫描仪上。',
      ),
    );
    setState(() {
      _code = code;
      _scanned = false;
      _lookup = null;
      _c.flight = null;
      _c.idMethod = null;
      _booking =
          currentMission.value?.airportGoal?.booking ??
          AirportBooking.random(code);
    });
    goTo(1);
  }

  int get _lookupLength => _lookup == _Lookup.booking ? 6 : 13;

  /// 예약번호나 전자항공권 번호를 누르는 화면을 연다.
  void _openLookup(_Lookup by) {
    say(
      by == _Lookup.booking
          ? _t(
              '예약 확인증에 있는 예약번호 6자리를 눌러 주세요.',
              'Please enter the 6-character booking reference.',
              '予約番号6桁を入力してください。',
              '请输入6位预订编号。',
            )
          : _t(
              '예약 확인증에 있는 전자항공권 번호 13자리를 눌러 주세요.',
              'Please enter the 13-digit e-ticket number.',
              'eチケット番号13桁を入力してください。',
              '请输入13位电子客票号。',
            ),
    );
    setState(() {
      _lookup = by;
      _typed = '';
      _notFound = false;
    });
  }

  /// 번호로 찾기를 그만두고 여권 스캔 화면으로 돌아간다.
  void _closeLookup() {
    say(
      _t(
        '여권을 스캐너에 올려 주세요.',
        'Please place your passport on the scanner.',
        '旅券をスキャナーに置いてください。',
        '请将护照放在扫描仪上。',
      ),
    );
    setState(() {
      _lookup = null;
      _typed = '';
      _notFound = false;
    });
  }

  void _type(String ch) {
    if (_typed.length >= _lookupLength) return;
    setState(() {
      _typed += ch;
      _notFound = false;
    });
  }

  void _erase() {
    if (_typed.isEmpty) return;
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  /// 누른 번호로 예약을 찾는다. 맞으면 여권을 확인했을 때처럼 항공편 고르기로 간다.
  void _findBooking() {
    final answer = _lookup == _Lookup.booking ? _bookingRef : _eticketNo;
    if (_typed == answer) {
      _confirmPassport();
      return;
    }
    say(
      _t(
        '예약을 찾을 수 없어요. 번호를 다시 확인해 주세요.',
        'Booking not found. Please check the number.',
        'ご予約が見つかりません。番号をご確認ください。',
        '未找到预订。请确认号码。',
      ),
    );
    setState(() {
      _notFound = true;
      _typed = '';
    });
  }

  /// 여권을 올려놓으면 잠깐 읽는 시늉을 하고 여권 정보를 보여 준다.
  Future<void> _scanPassport() async {
    if (_scanning) return;
    say(_readingText);
    setState(() => _scanning = true);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    setState(() {
      _scanning = false;
      _scanned = true;
    });
    say(_checkPassportText);
  }

  void _confirmPassport() {
    // 번호를 누르는 화면에서 왔으면 그 번호로, 아니면 여권으로 본인 확인을 한 것이다.
    _c.idMethod = switch (_lookup) {
      _Lookup.booking => 'booking',
      _Lookup.eticket => 'eticket',
      null => 'passport',
    };
    say(
      _t(
        '예약을 찾았어요. 타실 항공편을 골라 주세요.',
        'We found your booking. Please select your flight.',
        'ご予約が見つかりました。ご搭乗の便を選んでください。',
        '已找到您的预订。请选择航班。',
      ),
    );
    setState(() => _showDanger = false);
    goTo(2);
  }

  void _pickFlight(Flight f) {
    final dest = _dest(f);
    say(
      _t(
        '$dest 가는 ${f.flightId}편이에요. 위험물 안내를 읽어 주세요.',
        'Flight ${f.flightId} to $dest. Please read the dangerous goods notice.',
        '$dest行き${f.flightId}便です。危険物のご案内をお読みください。',
        '飞往$dest的${f.flightId}航班。请阅读危险品须知。',
      ),
    );
    setState(() {
      _c
        ..flight = f
        ..seat = null
        ..agreed = false;
      _showDanger = true;
    });
  }

  void _agreeDanger() {
    final seat = _autoSeat();
    setState(() {
      _c.agreed = true;
      _assigned = seat;
      _c.seat = seat;
      _seatNotice = false;
      _showDanger = false;
    });
    say(
      _t(
        '$seat 자리가 배정됐어요. 자리를 확인하고 확인 단추를 눌러 주세요.',
        'Seat $seat has been assigned. Please check it and press Confirm.',
        '座席$seatが割り当てられました。ご確認のうえ確認ボタンを押してください。',
        '已为您分配座位$seat。请确认后按确认按钮。',
      ),
    );
    goTo(3);
  }

  /// 이미 다른 사람이 고른 자리. 항공편에 따라 달라지되 같은 편이면 늘 같다(연습용).
  bool _taken(String seat) {
    // FNV 해시로 줄·열이 고르게 섞이게 한다(한 열이 통째로 막히지 않게).
    final key = '${_c.flight?.flightId}-$seat';
    var h = 0x811C9DC5;
    for (final c in key.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
    }
    return (h >> 7) % 3 == 0;
  }

  List<String> get _allSeats => [
    for (var r = 0; r < _rowCount; r++)
      for (final col in _cols) '${_firstRow + r}$col',
  ];

  /// 실제 키오스크처럼 체크인할 때 빈자리 하나를 정해 준다. 예약마다 달라지되 같은 예약이면 늘 같다.
  String _autoSeat() {
    final free = [
      for (final s in _allSeats)
        if (!_taken(s)) s,
    ];
    if (free.isEmpty) return _allSeats.first;
    var h = 0x811C9DC5;
    for (final c in '${_c.flight?.flightId}-$_bookingRef'.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
    }
    return free[h % free.length];
  }

  /// 자리는 체크인할 때 키오스크가 정해 준다. 다른 자리를 눌러도 바뀌지 않는다고 알려 준다.
  void _seatLocked() {
    final seat = _c.seat ?? '';
    final text = _t(
      '자리는 체크인할 때 자동으로 정해져서 바꿀 수 없어요. 내 자리는 $seat예요.',
      'Seats are assigned at check-in and cannot be changed. Your seat is $seat.',
      '座席はチェックイン時に自動で決まり、変更できません。お客様の座席は$seatです。',
      '座位在值机时自动分配，无法更改。您的座位是$seat。',
    );
    say(text);
    // 아래 확인 단추를 가리지 않게, 자리 화면 위쪽 안내를 크게 바꿔 보여 준다.
    setState(() => _seatNotice = true);
  }

  Future<void> _print() async {
    if (_printing) return;
    say(_printingText);
    setState(() => _printing = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    final mission = currentMission.value;
    final grade = mission == null
        ? null
        : gradeAirportMission(mission, _c, missionElapsedSec);
    setState(() {
      _printing = false;
      _grade = grade;
      finished = true;
    });
    say(
      _c.bags > 0
          ? _t(
              '탑승권과 수하물 태그가 나왔어요. 꼭 챙겨 가세요.',
              'Please take your boarding pass and bag tags.',
              '搭乗券と手荷物タグをお取りください。',
              '请取走您的登机牌和行李牌。',
            )
          : _t(
              '탑승권이 나왔어요. 꼭 챙겨 가세요.',
              'Please take your boarding pass.',
              '搭乗券をお取りください。',
              '请取走您的登机牌。',
            ),
    );
  }

  // ───────────── 말로 하기 ─────────────

  Future<bool> _onVoice(String heard) async {
    // 어느 언어로든 언어 이름을 말하면 화면 언어를 바꾼다(첫 화면에서).
    // "Korean Air"처럼 항공사 이름에 언어 이름이 들어 있으면 항공사가 먼저다.
    if (step == 0 && !finished && _airlineFrom(heard) == null) {
      final text = _norm(heard);
      const names = [
        ['한국어', '한국말', 'korean', '韓国語', '韩语'],
        ['영어', 'english', '英語', '英语'],
        ['일본어', 'japanese', '日本語', '日语'],
        ['중국어', 'chinese', '中国語', '中文', '汉语', '普通话'],
      ];
      for (final (i, words) in names.indexed) {
        if (i != _lang && words.any((w) => text.contains(_norm(w)))) {
          await _setLang(i);
          return true;
        }
      }
    }
    // 다른 언어일 때의 "처음으로", "뒤로"(한국어는 공통 틀이 알아듣는다).
    if (_lang != 0) {
      if (_heard(
        heard,
        const [],
        ['startover', 'home', 'quit', 'exit', 'cancel'],
        ['最初', 'やめ', '終了', 'キャンセル'],
        ['首页', '重新开始', '退出', '取消'],
      )) {
        leave();
        return true;
      }
      if (!finished &&
          step > 0 &&
          _heard(heard, const [], ['back', 'previous'], ['戻', '前へ'], [
            '返回',
            '上一步',
          ])) {
        say(_t('', 'Going back.', '前の画面に戻ります。', '返回上一页。'));
        goBack();
        return true;
      }
    }
    if (finished) {
      if (_heard(
        heard,
        ['확인', '끝', '받았'],
        ['done', 'ok', 'finish', 'thank', 'yes'],
        ['完了', '終わ', 'はい', 'ありがとう', 'ok'],
        ['完成', '好', '结束', '谢谢'],
      )) {
        leave();
        return true;
      }
      return false;
    }
    switch (step) {
      case 0:
        final code = _airlineFrom(heard);
        if (code != null) {
          _pickAirline(code);
          return true;
        }
        if (_heard(
          heard,
          ['체크인', '시작'],
          ['checkin', 'start'],
          ['チェックイン'],
          ['值机', '开始'],
        )) {
          say(_pickAirlineText);
          return true;
        }
        return false;
      case 1:
        if (!_scanned && _lookup != null) {
          // 번호를 말하면 그대로 누른 것으로 한다("K7Q2MX", "180 2345678901").
          final spoken = _norm(heard).toUpperCase().replaceAll(
            _lookup == _Lookup.booking ? RegExp('[^A-Z0-9]') : RegExp('[^0-9]'),
            '',
          );
          if (spoken.length == _lookupLength) {
            setState(() => _typed = spoken);
            _findBooking();
            return true;
          }
          if (_heard(heard, ['여권'], ['passport'], ['旅券', 'パスポート'], ['护照'])) {
            _closeLookup();
            return true;
          }
          if (_yes(heard, ['찾아', '조회']) && _typed.length == _lookupLength) {
            _findBooking();
            return true;
          }
          return false;
        }
        if (!_scanned) {
          // 전자항공권을 먼저 본다("e-ticket number"에는 booking이 없다).
          if (_heard(
            heard,
            ['전자항공권', '이티켓', '티켓번호', '항공권번호'],
            ['eticket', 'ticketnumber'],
            ['eチケット', '航空券番号'],
            ['电子客票', '客票号'],
          )) {
            _openLookup(_Lookup.eticket);
            return true;
          }
          if (_heard(
            heard,
            ['예약번호', '예약'],
            ['booking', 'reservation', 'reference'],
            ['予約'],
            ['预订', '预定'],
          )) {
            _openLookup(_Lookup.booking);
            return true;
          }
          if (_heard(
            heard,
            ['여권', '스캔', '올려', '읽어'],
            ['passport', 'scan'],
            ['旅券', 'パスポート', 'スキャン'],
            ['护照', '扫描'],
          )) {
            await _scanPassport();
            return true;
          }
          return false;
        }
        if (_yes(heard)) {
          _confirmPassport();
          return true;
        }
        return false;
      case 2:
        if (_showDanger) {
          if (_yes(heard, ['알겠', '읽었', '없어'])) {
            _agreeDanger();
            return true;
          }
          return false;
        }
        final f = _flightFrom(heard, _myFlights);
        if (f == null) return false;
        _pickFlight(f);
        return true;
      case 3:
        // "네", "이대로" 하면 배정된 자리로 넘어간다.
        if (_yes(heard, ['이대로'])) {
          goTo(4);
          return true;
        }
        // 자리는 바꿀 수 없다. 창가·통로·자리 번호를 말하면 그렇다고 알려 준다.
        if (_heard(
              heard,
              ['창가', '창문', '통로', '복도', '자리', '좌석'],
              ['window', 'aisle', 'isle', 'seat'],
              ['窓', '通路', '座席'],
              ['窗', '过道', '走道', '通道', '座位'],
            ) ||
            RegExp(r'(\d{2})\D{0,3}?([A-F])')
                .hasMatch(_norm(heard).toUpperCase())) {
          _seatLocked();
          return true;
        }
        return false;
      case 4:
        if (_heard(
              heard,
              ['없어', '없음', '없습', '안부'],
              ['none', 'nothing', 'zero', 'nobag', "don't", 'dont'],
              ['なし', 'ない', 'ありません', 'ゼロ'],
              ['没有', '不用', '无'],
            ) ||
            (_lang == 1 && _norm(heard) == 'no')) {
          setState(() => _c.bags = 0);
          say(_bagsText(0));
          return true;
        }
        final n = _count(heard);
        if (n != null && n <= 2) {
          setState(() => _c.bags = n);
          say(_bagsText(n));
          return true;
        }
        if (_yes(heard)) {
          goTo(5);
          return true;
        }
        return false;
      default:
        if (_yes(heard) ||
            _heard(
              heard,
              ['출력', '탑승권', '뽑'],
              ['print', 'boardingpass'],
              ['印刷', '搭乗券', '発行'],
              ['打印', '登机牌'],
            )) {
          await _print();
          return true;
        }
        return false;
    }
  }

  // ───────────── 화면 ─────────────

  @override
  Widget build(BuildContext context) {
    final (guide, body, bottom) = finished ? _doneStep() : _stepView();
    return frame(
      brand: _t('셀프 체크인', 'Self Check-in', 'セルフチェックイン', '自助值机'),
      icon: Icons.flight_takeoff,
      color: _color,
      labels: _labels,
      shownLabels: [
        _t('항공사', 'Airline', '航空会社', '航空公司'),
        _t('본인 확인', 'ID check', '本人確認', '身份确认'),
        _t('항공편', 'Flight', '便', '航班'),
        _t('좌석', 'Seat', '座席', '座位'),
        _t('수하물', 'Baggage', '手荷物', '行李'),
        _t('탑승권', 'Boarding pass', '搭乗券', '登机牌'),
      ],
      guide: guide,
      body: _PaperBody(child: body),
      bottom: bottom,
      onVoice: _onVoice,
    );
  }

  (String, Widget, Widget?) _stepView() => switch (step) {
    0 => (_pickAirlineText, _airlineBody(), null),
    1 =>
      _scanned
          ? (
              _checkPassportText,
              _passportInfoBody(),
              ElevatedButton(
                onPressed: _confirmPassport,
                child: Text(_t('정보가 맞아요', 'Confirm', '確認しました', '信息正确')),
              ),
            )
          : _lookup != null
          ? (
              _lookup == _Lookup.booking
                  ? _t(
                      '예약번호 6자리를 누르고 예약 찾기를 눌러 주세요.',
                      'Enter your 6-character booking reference and tap Find.',
                      '予約番号6桁を入力して「予約を検索」を押してください。',
                      '请输入6位预订编号，然后点击查找。',
                    )
                  : _t(
                      '전자항공권 번호 13자리를 누르고 예약 찾기를 눌러 주세요.',
                      'Enter your 13-digit e-ticket number and tap Find.',
                      'eチケット番号13桁を入力して「予約を検索」を押してください。',
                      '请输入13位电子客票号，然后点击查找。',
                    ),
              _lookupBody(),
              ElevatedButton(
                onPressed: _typed.length == _lookupLength ? _findBooking : null,
                child: Text(_t('예약 찾기', 'Find booking', '予約を検索', '查找预订')),
              ),
            )
          : (
              _scanning
                  ? _readingText
                  : _t(
                      '여권 사진이 있는 면을 아래로 해서 스캐너에 올려 주세요.',
                      'Place your passport photo page face down on the scanner.',
                      '顔写真のページを下にして、旅券をスキャナーに置いてください。',
                      '请将护照照片页朝下放在扫描仪上。',
                    ),
              _scanBody(),
              null,
            ),
    2 =>
      _showDanger
          ? (
              _t(
                '부치는 짐에 넣으면 안 되는 물건이에요. 읽고 동의해 주세요.',
                'These items are not allowed in checked baggage. Please read and agree.',
                'お預け荷物に入れられない物です。お読みのうえ同意してください。',
                '以下物品禁止托运。请阅读并同意。',
              ),
              _dangerBody(),
              ElevatedButton(
                onPressed: _agreeDanger,
                child: Text(_t('확인했어요 (동의)', 'I agree', '同意します', '我同意')),
              ),
            )
          : (
              _t(
                '예약된 항공편을 눌러 주세요.',
                'Please select your booked flight.',
                'ご予約の便を選んでください。',
                '请选择您预订的航班。',
              ),
              _flightBody(),
              null,
            ),
    3 => (
      // 다른 자리를 누르면 늘 보이는 맨 위 안내도 바꿀 수 없다는 말로 바꾼다(배치도를 내려 봐도 보인다).
      _seatNotice
          ? _t(
              '자리는 바꿀 수 없어요. 내 자리 $_assigned를 확인하고 아래 확인을 눌러 주세요.',
              'Seats cannot be changed. Check your seat $_assigned and press Confirm below.',
              '座席は変更できません。座席$_assignedをご確認のうえ、下の確認を押してください。',
              '座位无法更改。请确认您的座位$_assigned，然后按下方的确认。',
            )
          : _t(
              '배정된 자리를 확인해 주세요. 자리는 체크인할 때 정해져요.',
              'Please check your assigned seat. Seats are assigned at check-in.',
              '割り当てられた座席をご確認ください。座席はチェックイン時に決まります。',
              '请确认分配的座位。座位在值机时分配。',
            ),
      _seatBody(),
      ElevatedButton(
        onPressed: _c.seat == null ? null : () => goTo(4),
        child: Text(
          _c.seat == null
              ? _t('자리를 정하는 중', 'Assigning a seat', '座席を割り当て中', '正在分配座位')
              : '${_c.seat} ${_kindText(_c.seat!)} · ${_t('확인', 'Confirm', '確認', '确认')}',
        ),
      ),
    ),
    4 => (
      _t(
        '비행기 짐칸에 부칠 가방이 몇 개인가요?',
        'How many bags will you check in?',
        'お預けになる荷物は何個ですか？',
        '您要托运几件行李？',
      ),
      _bagBody(),
      ElevatedButton(
        onPressed: () => goTo(5),
        child: Text(
          _c.bags == 0
              ? _t(
                  '부칠 짐 없음 · 다음',
                  'No bags · Next',
                  '預け荷物なし · 次へ',
                  '无托运行李 · 下一步',
                )
              : _t(
                  '부칠 짐 ${_c.bags}개 · 다음',
                  '${_c.bags} bag(s) · Next',
                  '預け荷物 ${_c.bags}個 · 次へ',
                  '托运行李 ${_c.bags}件 · 下一步',
                ),
        ),
      ),
    ),
    _ => (
      _printing
          ? _printingText
          : _t(
              '내용이 맞는지 보고 탑승권을 뽑아 주세요.',
              'Please check the details and print your boarding pass.',
              '内容をご確認のうえ、搭乗券を印刷してください。',
              '请确认信息并打印登机牌。',
            ),
      _confirmBody(),
      ElevatedButton(
        onPressed: _printing ? null : _print,
        child: Text(
          _printing
              ? _t('출력 중…', 'Printing…', '印刷中…', '正在打印…')
              : _t('탑승권 출력', 'Print boarding pass', '搭乗券を印刷', '打印登机牌'),
        ),
      ),
    ),
  };

  /// 첫 화면: 언어와 항공사. 인천공항 공용 키오스크처럼 항공사를 먼저 고른다.
  Widget _airlineBody() {
    final flights = _flights;
    if (flights == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final airlines = _airlines;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0B4F8A), Color(0xFF1C74C4)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SELF CHECK-IN',
                style: TextStyle(
                  fontSize: 15,
                  letterSpacing: 2,
                  color: Color(0xFFB9D6F2),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _t('셀프 체크인', 'Self Check-in', 'セルフチェックイン', '自助值机'),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _t(
                  '예약하신 항공편의 탑승권을 직접 발급받을 수 있어요.',
                  'Get your boarding pass for a booked flight.',
                  'ご予約便の搭乗券を発行できます。',
                  '可为已预订的航班办理登机牌。',
                ),
                style: const TextStyle(fontSize: 17, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final (i, lang) in _langNames.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _LangChip(
                  label: lang,
                  selected: i == _lang,
                  onTap: () => _setLang(i),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Text(
          _t('항공사를 선택해 주세요', 'Select your airline', '航空会社を選択してください', '请选择航空公司'),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth >= 520 ? 3 : 2;
            final w = (c.maxWidth - 10 * (columns - 1)) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in airlines.entries)
                  SizedBox(
                    width: w,
                    child: KioskCard(
                      onTap: () => _pickAirline(e.key),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          _AirlineBadge(code: e.key),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _airlineText(e.key),
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (flights.any((f) => f.fromPublicData)) ...[
          const SizedBox(height: 14),
          Text(
            _t(
              '지금 체크인할 수 있는 오늘 인천공항 출발편이에요 (인천국제공항공사 운항현황)',
              "Today's ICN departures open for check-in (Incheon Airport flight data)",
              '本日チェックイン可能な仁川空港出発便です（仁川国際空港公社 運航情報）',
              '今日可办理值机的仁川机场出发航班（仁川国际机场公社 航班信息）',
            ),
            style: const TextStyle(fontSize: 15, color: ToneColors.mutedInk),
          ),
        ],
      ],
    );
  }

  /// 여권 스캐너 안내.
  Widget _scanBody() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${_code == null ? '' : _airlineText(_code!)} ${_t('체크인', 'Check-in', 'チェックイン', '值机')}',
          style: const TextStyle(fontSize: 18, color: ToneColors.mutedInk),
        ),
        const SizedBox(height: 8),
        KioskCard(
          onTap: _scanning ? null : _scanPassport,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Column(
            children: [
              // 넓은 유리판 위에 펼친 여권을 엎어 올려놓는 그림(카드처럼 꽂지 않는다).
              PassportScanner(
                scanning: _scanning,
                placeLabel: _t('여기에 펼쳐 놓기', 'Place it open here', 'ここに開いて置く', '打开放在这里'),
                coverTitle: _t('대한민국 여권', 'REPUBLIC OF KOREA', '大韓民国 旅券', '大韩民国 护照'),
              ),
              const SizedBox(height: 14),
              Text(
                _scanning
                    ? _t(
                        '여권을 읽는 중…',
                        'Reading passport…',
                        '旅券を読み取り中…',
                        '正在读取护照…',
                      )
                    : _t('여권 올려놓기', 'Scan passport', '旅券をスキャン', '扫描护照'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _scanning
                    ? _t(
                        '여권을 움직이지 말고 기다려 주세요',
                        'Please do not move your passport',
                        '旅券を動かさずにお待ちください',
                        '请勿移动护照',
                      )
                    : _t(
                        '여권을 펼쳐 사진 면을 아래로, 노란 꺾쇠(안쪽 끝)에 맞춰 놓아 주세요\n(연습: 누르면 올려놓은 것으로 해요)',
                        'Place the photo page face down,\naligned to the far edge of the scanner',
                        '顔写真のページを下にして、\nスキャナーの奥に合わせて置いてください',
                        '请将照片页朝下，\n对齐扫描仪内侧边缘放置',
                      ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  color: ToneColors.mutedInk,
                  height: 1.4,
                ),
              ),
              if (_scanning) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(minHeight: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final (i, (by, other)) in [
              (
                _Lookup.booking,
                _t('예약번호로 찾기', 'Booking reference', '予約番号', '预订编号'),
              ),
              (
                _Lookup.eticket,
                _t('전자항공권 번호', 'E-ticket number', 'eチケット番号', '电子客票号'),
              ),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _scanning ? null : () => _openLookup(by),
                  child: Text(other, style: const TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// 예약번호·전자항공권 번호를 누르는 화면.
  /// 위에는 연습용 예약 확인증을, 가운데에는 누른 번호를, 아래에는 키패드를 둔다.
  Widget _lookupBody() {
    final booking = _lookup == _Lookup.booking;
    final shown = booking
        ? _typed.padRight(6, '_').split('').join(' ')
        : _eticketText(_typed.padRight(13, '_'));
    TextStyle mark(bool on) => TextStyle(
      fontSize: 18,
      fontWeight: on ? FontWeight.bold : FontWeight.normal,
      color: on ? _color : ToneColors.mutedInk,
      backgroundColor: on ? PracticePalette.of(context).credit.fill : null,
    );
    // 키패드까지 한 번에 그려 둔다(ListView는 화면 밖 키를 안 그린다).
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${_code == null ? '' : _airlineText(_code!)} ${_t('체크인', 'Check-in', 'チェックイン', '值机')}',
            style: const TextStyle(fontSize: 18, color: ToneColors.mutedInk),
          ),
          const SizedBox(height: 8),
          // 손님이 들고 온 예약 확인증(e-티켓). 연습에서는 여기 적힌 번호를 보고 누른다.
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: _airportTone(context).border,
                width: 1.2,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t(
                    '내 예약 확인증 (연습)',
                    'My e-ticket receipt (practice)',
                    'ご予約確認書（練習）',
                    '我的行程单（练习）',
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: ToneColors.mutedInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_t('승객', 'Passenger', '搭乗者', '旅客')}  $_surname/$_givenName',
                  style: const TextStyle(fontSize: 18),
                ),
                Text(
                  '${_t('예약번호', 'Booking ref.', '予約番号', '预订编号')}  $_bookingRef',
                  style: mark(booking),
                ),
                Text(
                  '${_t('전자항공권', 'E-ticket', 'eチケット', '电子客票')}  ${_eticketText(_eticketNo)}',
                  style: mark(!booking),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            booking
                ? _t(
                    '예약번호 (6자리)',
                    'Booking reference (6)',
                    '予約番号（6桁）',
                    '预订编号（6位）',
                  )
                : _t(
                    '전자항공권 번호 (13자리)',
                    'E-ticket number (13 digits)',
                    'eチケット番号（13桁）',
                    '电子客票号（13位）',
                  ),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Container(
            key: const ValueKey('lookup-display'),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: _notFound ? PracticePalette.of(context).retry.fill : _softFill,
              border: Border.all(
                color: _notFound ? _alert : _color,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                shown,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
          if (_notFound) ...[
            const SizedBox(height: 6),
            Text(
              _t(
                '예약을 찾을 수 없어요. 번호를 다시 확인해 주세요.',
                'Booking not found. Please check the number.',
                'ご予約が見つかりません。番号をご確認ください。',
                '未找到预订。请确认号码。',
              ),
              style: const TextStyle(fontSize: 16, color: _alert),
            ),
          ],
          const SizedBox(height: 12),
          ..._keypad(booking),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _closeLookup,
              icon: const Icon(Icons.arrow_back),
              label: Text(
                _t('여권으로 할게요', 'Use passport instead', '旅券で手続きする', '改用护照'),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 예약번호는 숫자와 영문 키보드, 전자항공권 번호는 숫자 키패드.
  List<Widget> _keypad(bool letters) {
    final rows = letters
        ? const ['1234567890', 'QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM<']
        : const ['123', '456', '789', '<0'];
    return [
      for (final row in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              for (final ch in row.split(''))
                Expanded(
                  flex: ch == '<' ? (letters ? 3 : 1) : 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: SizedBox(
                      height: letters ? 46 : 56,
                      child: OutlinedButton(
                        key: ValueKey('key-$ch'),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          backgroundColor: Colors.white,
                          foregroundColor: ToneColors.ink,
                          side: BorderSide(
                            color: _airportTone(context).border,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: ch == '<' ? _erase : () => _type(ch),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ch == '<'
                              ? Icon(
                                  Icons.backspace_outlined,
                                  semanticLabel: _t(
                                    '지우기',
                                    'Delete',
                                    '削除',
                                    '删除',
                                  ),
                                )
                              : Text(
                                  ch,
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontSize: letters ? 18 : 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              // 숫자 키패드 마지막 줄은 지우기·0 두 칸이라 한 칸을 비운다.
              if (!letters && row.length == 2)
                const Expanded(child: SizedBox()),
            ],
          ),
        ),
    ];
  }

  Widget _passportInfoBody() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KioskCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ToneDot(
                    icon: Icons.verified_user,
                    color: PracticePalette.of(context).practice.accent,
                    size: 34,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _t(
                        '여권을 읽었어요',
                        'Passport scanned',
                        '旅券を読み取りました',
                        '护照读取完成',
                      ),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              Divider(height: 24, color: _airportTone(context).border),
              _row(_t('성', 'Surname', '姓', '姓'), _surname),
              _row(_t('이름', 'Given name', '名', '名'), _givenName),
              _row(
                _t('국적', 'Nationality', '国籍', '国籍'),
                _t('대한민국 (KOR)', 'Korea (KOR)', '韓国 (KOR)', '韩国 (KOR)'),
              ),
              _row(_t('여권번호', 'Passport No.', '旅券番号', '护照号码'), 'M123****8'),
              _row(_t('만료일', 'Expiry', '有効期限', '有效期至'), '2031.05.20'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _softFill,
            border: Border.all(color: _airportTone(context).border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            _t(
              '여권 정보가 예약한 이름과 같아야 체크인할 수 있어요. 연습용 이름이에요.',
              'The name on your passport must match your booking.',
              '旅券の氏名がご予約の氏名と一致している必要があります。',
              '护照姓名须与预订姓名一致。',
            ),
            style: const TextStyle(fontSize: 17, height: 1.45),
          ),
        ),
      ],
    );
  }

  /// 예약 조회 결과. 고른 항공사의 오늘 편을 예약처럼 보여 준다.
  Widget _flightBody() {
    final flights = _myFlights;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          _t(
            '$_surname $_givenName 님의 예약 · ${_airlineText(_code ?? '')}',
            'Bookings for $_surname $_givenName · ${_airlineText(_code ?? '')}',
            '$_surname $_givenName 様のご予約 · ${_airlineText(_code ?? '')}',
            '$_surname $_givenName 的预订 · ${_airlineText(_code ?? '')}',
          ),
          style: const TextStyle(fontSize: 17, color: ToneColors.mutedInk),
        ),
        const SizedBox(height: 10),
        for (final f in flights) ...[
          KioskCard(
            onTap: () => _pickFlight(f),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _AirlineBadge(code: _codeOf(f), size: 34),
                    const SizedBox(width: 8),
                    Text(
                      f.flightId,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      f.departTime,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: _color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      _t('인천', 'Incheon', '仁川', '仁川'),
                      style: const TextStyle(fontSize: 20),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.flight, color: _color, size: 22),
                    ),
                    Expanded(
                      child: Text(
                        _dest(f),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  [
                    _t('오늘 출발', 'Departs today', '本日出発', '今日出发'),
                    if (f.terminal.isNotEmpty) f.terminal,
                    _t('탑승객 1명', '1 passenger', '搭乗者 1名', '乘客 1名'),
                  ].join(' · '),
                  style: const TextStyle(fontSize: 16, color: ToneColors.mutedInk),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton(
          onPressed: () => goTo(0),
          child: Text(
            _t('다른 항공사 고르기', 'Choose another airline', '他の航空会社を選ぶ', '选择其他航空公司'),
          ),
        ),
      ],
    );
  }

  /// 위험물 안내. 실제 키오스크처럼 동의해야 다음으로 간다.
  Widget _dangerBody() {
    final items = [
      (
        Icons.battery_charging_full,
        _t('보조배터리', 'Power banks', 'モバイルバッテリー', '充电宝'),
      ),
      (
        Icons.local_fire_department,
        _t('라이터·성냥', 'Lighters·matches', 'ライター·マッチ', '打火机·火柴'),
      ),
      (Icons.smoking_rooms, _t('전자담배', 'E-cigarettes', '電子たばこ', '电子烟')),
      (Icons.air, _t('스프레이·가스', 'Sprays·gas', 'スプレー·ガス', '喷雾·气体')),
      (Icons.science, _t('불붙는 물질', 'Flammables', '引火性物質', '易燃物品')),
      (
        Icons.content_cut,
        _t(
          '칼·가위\n(들고 타기 안 됨)',
          'Knives·scissors\n(no carry-on)',
          '刃物·はさみ\n(機内持込不可)',
          '刀具·剪刀\n(不可随身携带)',
        ),
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          _t(
            '부치는 짐에 넣을 수 없는 물건',
            'Not allowed in checked baggage',
            'お預け荷物に入れられない物',
            '禁止托运的物品',
          ),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.95,
          children: [
            for (final (icon, label) in items)
              Container(
                decoration: BoxDecoration(
                  color: PracticePalette.of(context).credit.fill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: PracticePalette.of(context).credit.border,
                  ),
                ),
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 옅은 벽돌색 동그라미 안의 경고 그림.
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: PracticePalette.of(context).retry.fill,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: PracticePalette.of(context).retry.border,
                        ),
                      ),
                      child: Icon(icon, size: 30, color: _alert),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _softFill,
            border: Border.all(color: _airportTone(context).border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            _t(
              '· 보조배터리·라이터·전자담배는 들고 타는 가방에 넣어 주세요.\n'
                  '· 물·화장품 같은 액체는 100ml 이하만 들고 탈 수 있어요.\n'
                  '· 동의하지 않으면 셀프 체크인을 할 수 없어요.',
              '· Keep power banks, lighters and e-cigarettes in your carry-on.\n'
                  '· Liquids in carry-on: 100ml or less per container.\n'
                  '· You must agree to continue self check-in.',
              '· モバイルバッテリー·ライター·電子たばこは機内持ち込み手荷物へ。\n'
                  '· 機内に持ち込める液体は100ml以下の容器のみです。\n'
                  '· 同意しないとセルフチェックインはできません。',
              '· 充电宝、打火机、电子烟请放入随身行李。\n'
                  '· 随身携带液体每件不超过100ml。\n'
                  '· 不同意则无法办理自助值机。',
            ),
            style: const TextStyle(fontSize: 17, height: 1.5),
          ),
        ),
      ],
    );
  }

  /// 비행기 자리 배치도. 왼쪽 세 자리, 가운데 통로, 오른쪽 세 자리.
  Widget _seatBody() {
    Widget seat(String name) {
      final taken = _taken(name);
      final picked = _c.seat == name;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: AspectRatio(
            aspectRatio: 1,
            child: Semantics(
              label:
                  '$name ${_kindText(name)}${taken ? ', ${_t('다른 손님 자리', 'taken', '他のお客様', '已被占用')}' : picked ? ', ${_t('내 자리', 'my seat', 'お客様の座席', '我的座位')}' : ''}',
              selected: picked,
              child: Material(
                color: taken ? _takenFill : (picked ? _color : Colors.white),
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(10),
                    bottom: Radius.circular(4),
                  ),
                  side: BorderSide(
                    color: taken
                        ? _takenBorder
                        : (picked ? _color : _seatBorder(context)),
                    width: picked ? 2.5 : 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  // 내 자리 말고 다른 자리를 누르면 바꿀 수 없다고 알려 준다.
                  onTap: picked ? null : _seatLocked,
                  child: Center(
                    child: taken
                        ? const Icon(
                            Icons.close,
                            size: 16,
                            color: Color(0xFFA9A398),
                          )
                        : Text(
                            name.substring(name.length - 1),
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: picked ? Colors.white : _color,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget legend(Color fill, Color border, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: fill,
            border: Border.all(color: border, width: 1.5),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 14)),
      ],
    );

    const small = TextStyle(fontSize: 13, color: ToneColors.mutedInk);
    final f = _c.flight!;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          '${f.flightId} · ${_t('인천', 'Incheon', '仁川', '仁川')} → ${_dest(f)}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        if (_assigned != null) ...[
          Text(
            '${_t('배정된 자리', 'Assigned seat', '割当座席', '已分配座位')}: $_assigned (${_kindText(_assigned!)})',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Container(
            padding: _seatNotice
                ? const EdgeInsets.all(12)
                : EdgeInsets.zero,
            decoration: _seatNotice
                ? BoxDecoration(
                    color: const Color(0xFFFFF1E8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD9480F), width: 2),
                  )
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: _seatNotice ? 24 : 18,
                  color: _seatNotice
                      ? const Color(0xFFD9480F)
                      : ToneColors.mutedInk,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    liveRegion: _seatNotice,
                    child: Text(
                      _seatNotice
                          ? _t(
                              '자리는 체크인할 때 자동으로 정해져서 바꿀 수 없어요. 내 자리는 $_assigned예요.',
                              'Seats are assigned at check-in and cannot be changed. Your seat is $_assigned.',
                              '座席はチェックイン時に自動で決まり、変更できません。お客様の座席は$_assignedです。',
                              '座位在值机时自动分配，无法更改。您的座位是$_assigned。',
                            )
                          : _t(
                              '자리는 체크인할 때 자동으로 정해져서 바꿀 수 없어요.',
                              'Seats are assigned at check-in and cannot be changed.',
                              '座席はチェックイン時に自動で決まり、変更できません。',
                              '座位在值机时自动分配，无法更改。',
                            ),
                      style: TextStyle(
                        fontSize: _seatNotice ? 18 : 15,
                        fontWeight:
                            _seatNotice ? FontWeight.w800 : FontWeight.w400,
                        color: _seatNotice
                            ? const Color(0xFF111111)
                            : ToneColors.mutedInk,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            legend(_color, _color, _t('내 자리', 'My seat', 'お客様の座席', '我的座位')),
            legend(
              Colors.white,
              _seatBorder(context),
              _t('빈자리', 'Empty', '空席', '空位'),
            ),
            legend(
              _takenFill,
              _takenBorder,
              _t('다른 손님 자리', 'Taken', '他のお客様', '已被占用'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          decoration: BoxDecoration(
            color: _softFill,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(60),
              bottom: Radius.circular(16),
            ),
            border: Border.all(color: _airportTone(context).border),
          ),
          child: Column(
            children: [
              Text('▲ ${_t('비행기 앞쪽', 'Front', '機首側', '机头方向')}', style: small),
              const SizedBox(height: 6),
              Row(
                children: [
                  const SizedBox(width: 30),
                  for (final col in _cols) ...[
                    if (col == 'D') const SizedBox(width: 22),
                    Expanded(
                      child: Text(
                        col,
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              for (var r = 0; r < _rowCount; r++) ...[
                Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(
                        '${_firstRow + r}',
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    for (final col in _cols) ...[
                      if (col == 'D') const SizedBox(width: 22),
                      seat('${_firstRow + r}$col'),
                    ],
                  ],
                ),
                if (_firstRow + r == _exitAfterRow)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.chevron_left,
                          size: 18,
                          color: Color(0xFF48694D),
                        ),
                        Expanded(
                          child: Text(
                            _t('비상구 EXIT', 'EXIT', '非常口 EXIT', '紧急出口 EXIT'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF48694D),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: Color(0xFF48694D),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _t(
            '창가는 양쪽 끝(A, F), 통로는 가운데 길 옆(C, D)이에요.',
            'Window: A, F · Aisle: C, D',
            '窓側: A, F · 通路側: C, D',
            '靠窗: A, F · 靠过道: C, D',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: ToneColors.mutedInk),
        ),
      ],
    );
  }

  Widget _bagBody() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KioskCard(
          child: CountRow(
            label: _t('부칠 짐', 'Checked bags', '預け荷物', '托运行李'),
            note: _t(
              '가방 1개에 23kg까지 (항공사·좌석 등급마다 달라요)',
              'Up to 23kg per bag (varies by airline and class)',
              '1個23kgまで（航空会社·座席クラスにより異なります）',
              '每件不超过23kg（因航空公司和舱位而异）',
            ),
            value: _c.bags,
            max: 2,
            onChanged: (v) {
              setState(() => _c.bags = v);
              say(_bagsText(v));
            },
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _softFill,
            border: Border.all(color: _airportTone(context).border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            _t(
              '· 들고 타는 가방은 작은 가방 1개(10kg쯤)와 개인 물건 1개예요.\n'
                  '· 부칠 짐이 있으면 탑승권과 함께 수하물 태그가 나와요. '
                  '가방에 붙인 뒤 셀프 백드롭이나 항공사 카운터에서 부쳐요.',
              '· Carry-on: 1 small bag (about 10kg) and 1 personal item.\n'
                  '· Bag tags print with your boarding pass. Attach them and drop '
                  'your bags at Self Bag Drop or the airline counter.',
              '· 機内持ち込みは小型手荷物1個（約10kg）と身の回り品1個です。\n'
                  '· 預け荷物がある場合は搭乗券と一緒に手荷物タグが出ます。'
                  '荷物に付けてセルフバッグドロップか航空会社カウンターへ。',
              '· 随身行李为小件行李1件（约10kg）和个人物品1件。\n'
                  '· 有托运行李时，会与登机牌一起打印行李牌。'
                  '贴好后到自助行李托运或航空公司柜台托运。',
            ),
            style: const TextStyle(fontSize: 17, height: 1.5),
          ),
        ),
      ],
    );
  }

  Widget _confirmBody() {
    final f = _c.flight!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KioskCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${_t('인천', 'Incheon', '仁川', '仁川')} → ${_dest(f)}',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Divider(height: 22, color: _airportTone(context).border),
              _row(
                _t('탑승객', 'Passenger', '搭乗者', '乘客'),
                '$_surname $_givenName',
              ),
              _row(
                _t('항공편', 'Flight', '便名', '航班'),
                '${f.flightId} · ${_airlineText(_codeOf(f))}',
              ),
              _row(
                _t('출발', 'Departure', '出発', '出发'),
                '${_t('오늘', 'Today', '本日', '今日')} ${f.departTime}',
              ),
              _row(
                _t('자리', 'Seat', '座席', '座位'),
                '${_c.seat} (${_kindText(_c.seat!)})',
              ),
              _row(
                _t('부칠 짐', 'Bags', '預け荷物', '托运行李'),
                _c.bags == 0
                    ? _t('없음', 'None', 'なし', '无')
                    : _t(
                        '${_c.bags}개',
                        '${_c.bags}',
                        '${_c.bags}個',
                        '${_c.bags}件',
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_printing)
          const LinearProgressIndicator(minHeight: 8)
        else
          OutlinedButton(
            onPressed: () => goTo(3),
            child: Text(_t('자리 다시 고르기', 'Change seat', '座席を変更', '更改座位')),
          ),
      ],
    );
  }

  (String, Widget, Widget?) _doneStep() {
    final f = _c.flight!;
    final goal = currentMission.value?.airportGoal;
    return (
      _c.bags > 0
          ? _t(
              '탑승권과 수하물 태그가 나왔어요. 짐은 셀프 백드롭이나 카운터에서 부쳐 주세요.',
              'Your boarding pass and bag tags are ready. Drop your bags at Self Bag Drop or the counter.',
              '搭乗券と手荷物タグが出ました。荷物はセルフバッグドロップかカウンターでお預けください。',
              '登机牌和行李牌已打印。请到自助行李托运或柜台托运行李。',
            )
          : _t(
              '탑승권이 나왔어요. 바로 출국장으로 가시면 돼요.',
              'Your boarding pass is ready. Please proceed to departures.',
              '搭乗券が出ました。そのまま出国エリアへお進みください。',
              '登机牌已打印。请前往出境区域。',
            ),
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MissionOutcome(
            grade: _grade,
            answer: goal == null ? null : _c.answerFor(goal),
            okText: '미션대로 체크인했어요.',
            failText: '미션과 다르게 체크인했어요.',
          ),
          _BoardingPass(
            flight: f,
            destination: _dest(f),
            lang: _lang,
            airline: _airlineText(_codeOf(f)),
            seat: _c.seat ?? '',
            name: '$_surname/$_givenName',
          ),
          if (_c.bags > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: PracticePalette.of(context).credit.fill,
                border: Border.all(
                  color: PracticePalette.of(context).credit.border,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  ToneDot(
                    icon: Icons.luggage,
                    color: PracticePalette.of(context).credit.accent,
                    size: 42,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _t(
                        '수하물 태그 ${_c.bags}장이 나왔어요 (연습). 가방 손잡이에 붙여 주세요.',
                        '${_c.bags} bag tag(s) printed. Attach them to your bag handle.',
                        '手荷物タグ${_c.bags}枚が出ました。荷物の持ち手に付けてください。',
                        '已打印行李牌${_c.bags}张。请贴在行李提手上。',
                      ),
                      style: const TextStyle(fontSize: 18, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            _t('다음에 할 일', 'Next steps', '次の手順', '接下来'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (_c.bags > 0)
                '1. ${_t('셀프 백드롭이나 ${_airlineText(_codeOf(f))} 카운터에서 짐 부치기', 'Drop your bags at Self Bag Drop or the ${_airlineText(_codeOf(f))} counter', 'セルフバッグドロップか${_airlineText(_codeOf(f))}カウンターで荷物を預ける', '在自助行李托运或${_airlineText(_codeOf(f))}柜台托运行李')}',
              '${_c.bags > 0 ? 2 : 1}. ${_t('출국장에서 보안 검색과 출국 심사 받기', 'Go through security and immigration', '保安検査と出国審査を受ける', '通过安检和出境检查')}',
              '${_c.bags > 0 ? 3 : 2}. ${_t('${f.boardingTime}까지 ${f.gate.isEmpty ? '전광판에 나온' : '${f.gate}번'} 탑승구로 가기', 'Be at gate ${f.gate.isEmpty ? '(see screens)' : f.gate} by ${f.boardingTime}', '${f.boardingTime}までに${f.gate.isEmpty ? '案内表示の' : '${f.gate}番'}搭乗口へ', '${f.boardingTime}前到达${f.gate.isEmpty ? '屏幕显示的' : '${f.gate}号'}登机口')}',
            ].join('\n'),
            style: const TextStyle(fontSize: 18, height: 1.55),
          ),
        ],
      ),
      ElevatedButton(
        onPressed: leave,
        child: Text(_t('확인', 'Done', '完了', '完成')),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(fontSize: 18, color: ToneColors.mutedInk),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}

/// 키오스크 화면 바탕: 크림색 종이와 차분한 먹색 글자(연습 방식 화면과 같은 느낌).
class _PaperBody extends StatelessWidget {
  const _PaperBody({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(
          bodyColor: ToneColors.ink,
          displayColor: ToneColors.ink,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: ToneColors.ink),
        child: ColoredBox(color: ToneColors.paper, child: child),
      ),
    );
  }
}

/// 언어 고르기 단추.
class _LangChip extends StatelessWidget {
  const _LangChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const color = _brandColor;
    return Material(
      color: selected ? color : _softFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: selected ? color : _airportTone(context).border,
          width: 1.5,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 항공사 코드 표시(로고 대신). 코드마다 색이 정해져 있다.
class _AirlineBadge extends StatelessWidget {
  const _AirlineBadge({required this.code, this.size = 44});

  final String code;
  final double size;

  static const _palette = [
    Color(0xFF1B5FAA),
    Color(0xFFB3261E),
    Color(0xFFE8710A),
    Color(0xFF6B3FA0),
    Color(0xFF0B7A5F),
    Color(0xFF5F6B7A),
  ];

  @override
  Widget build(BuildContext context) {
    final color =
        _palette[code.codeUnits.fold<int>(0, (a, b) => a + b) %
            _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Text(
        code,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.4,
        ),
      ),
    );
  }
}

/// 실제 탑승권처럼 생긴 연습용 탑승권.
class _BoardingPass extends StatelessWidget {
  const _BoardingPass({
    required this.flight,
    required this.destination,
    required this.lang,
    required this.airline,
    required this.seat,
    required this.name,
  });

  final Flight flight;

  /// 화면 언어로 된 목적지 이름.
  final String destination;

  /// 화면 언어(0 한국어, 1 English, 2 日本語, 3 中文).
  final int lang;
  final String airline;
  final String seat;
  final String name;

  @override
  Widget build(BuildContext context) {
    const color = _brandColor;
    // 탑승권은 실제처럼 영어가 함께 적힌다. 앞의 작은 글씨만 화면 언어로 바꾼다.
    String t(String ko, String ja, String zh) => switch (lang) {
      0 => '$ko ',
      2 => '$ja ',
      3 => '$zh ',
      _ => '',
    };
    final now = DateTime.now();
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    final date =
        '${now.day.toString().padLeft(2, '0')}${months[now.month - 1]}';

    Widget cell(
      String label,
      String value, {
      double size = 22,
      Color? valueColor,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: ToneColors.mutedInk),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w800,
              color: valueColor ?? ToneColors.ink,
            ),
          ),
        ),
      ],
    );

    // 그림자 없이 종이색 바탕과 얇은 테두리(연습 방식 카드와 같은 느낌).
    return Container(
      decoration: BoxDecoration(
        color: ToneColors.paper,
        border: Border.all(color: _airportTone(context).border, width: 1.2),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$airline  BOARDING PASS',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  switch (lang) {
                    0 => '탑승권 (연습)',
                    2 => '搭乗券',
                    3 => '登机牌',
                    _ => 'PRACTICE',
                  },
                  style: const TextStyle(
                    color: Color(0xFFB9D6F2),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cell('${t('성명', '氏名', '姓名')}NAME', name, size: 19),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: cell(
                        '${t('출발', '出発', '出发')}FROM',
                        '${['인천', 'Incheon', '仁川', '仁川'][lang]} ICN',
                        size: 20,
                      ),
                    ),
                    const Icon(Icons.flight_takeoff, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: cell(
                        '${t('도착', '到着', '到达')}TO',
                        destination,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: cell(
                        '${t('편명', '便名', '航班')}FLIGHT',
                        flight.flightId,
                      ),
                    ),
                    Expanded(child: cell('${t('날짜', '日付', '日期')}DATE', date)),
                    Expanded(
                      child: cell(
                        '${t('출발', '出発', '出发')}DEP',
                        flight.departTime,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // 절취선
          Row(
            children: List.generate(
              30,
              (i) => Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 8,
                  ),
                  color: i.isEven
                      ? _airportTone(context).border
                      : Colors.transparent,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: cell(
                        '${t('탑승구', '搭乗口', '登机口')}GATE',
                        flight.gate.isEmpty ? '-' : flight.gate,
                        size: 26,
                        valueColor: color,
                      ),
                    ),
                    Expanded(
                      child: cell(
                        '${t('탑승 시작', '搭乗開始', '登机')}BOARDING',
                        flight.boardingTime,
                        size: 26,
                        valueColor: color,
                      ),
                    ),
                    Expanded(
                      child: cell(
                        '${t('좌석', '座席', '座位')}SEAT',
                        seat,
                        size: 26,
                        valueColor: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: cell(
                        '${t('터미널', 'ターミナル', '航站楼')}TERMINAL',
                        flight.terminal.isEmpty ? '-' : flight.terminal,
                        size: 18,
                      ),
                    ),
                    Expanded(
                      child: cell(
                        '${t('탑승 그룹', 'グループ', '登机组')}ZONE',
                        '3',
                        size: 18,
                      ),
                    ),
                    Expanded(
                      child: cell(
                        '${t('순번', '整理番号', '序号')}SEQ',
                        '042',
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // 바코드처럼 보이는 줄무늬(연습용, 읽히지 않는다).
                SizedBox(
                  height: 40,
                  child: Row(
                    children: [
                      for (var i = 0; i < 96; i++)
                        Expanded(
                          flex: (i * 7 % 3) + 1,
                          child: Container(
                            color: i.isOdd || i % 7 == 0
                                ? ToneColors.paper
                                : ToneColors.ink,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
