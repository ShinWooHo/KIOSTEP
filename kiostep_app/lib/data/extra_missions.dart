import 'dart:math';

import 'package:material_ui/material_ui.dart' show Color;

import 'mission_models.dart';
import 'models.dart';

// 패스트푸드·영화관·공항 키오스크의 데이터와 미션 채점.
//
// 세 업종의 미션 정답은 "값|값|값" 한 줄 글로도 만든다([FastfoodOrder.answer] 등).
// 크레딧이 걸린 오늘의 미션은 서버가 이 글을 남겨 둔 정답과 글자 그대로 견주므로,
// 서버(ExtraMissionGenerator)와 번호·차례가 같아야 한다.

// ───────────────────────── 패스트푸드 ─────────────────────────

/// 메뉴 하나. [extra]는 세트의 사이드·음료를 이것으로 바꿀 때 더 내는 돈.
class FoodItem {
  const FoodItem(this.id, this.name, this.price, this.emoji, {this.extra = 0});

  final String id;
  final String name;

  /// 단품 값(연습용 값이며 실제 매장과 다를 수 있다).
  final int price;
  final String emoji;
  final int extra;
}

/// 패스트푸드 가게. 가게마다 버거가 다르고, 세트의 사이드·음료는 같은 종류를 쓴다.
class FastfoodBrand {
  const FastfoodBrand({
    required this.id,
    required this.name,
    required this.color,
    required this.onColor,
    required this.burgers,
  });

  /// 서버와 같은 키(burgerking / mcdonalds / lotteria).
  final String id;
  final String name;

  /// 간판 색과 그 위의 글씨 색.
  final Color color;
  final Color onColor;
  final List<FoodItem> burgers;

  static const burgerking = FastfoodBrand(
    id: 'burgerking',
    name: '버거킹',
    color: Color(0xFF8A2B0E),
    onColor: Color(0xFFFFE9B5),
    burgers: [
      FoodItem('whopper', '와퍼', 7100, '🍔'),
      FoodItem('cheese-whopper', '치즈와퍼', 7700, '🧀'),
      FoodItem('bulgogi-whopper', '불고기와퍼', 7400, '🥩'),
      FoodItem('whopper-jr', '와퍼주니어', 4700, '🍔'),
      FoodItem('cheese-whopper-jr', '치즈와퍼주니어', 5300, '🧀'),
      FoodItem('quattro-cheese-whopper', '콰트로치즈와퍼', 8200, '🧀'),
      FoodItem('shrimp-whopper', '통새우와퍼', 8200, '🍤'),
      FoodItem('monster-whopper', '몬스터와퍼', 9300, '🍔'),
      FoodItem('garlic-bulgogi-whopper', '갈릭불고기와퍼', 7900, '🧄'),
      FoodItem('long-chicken', '롱치킨버거', 5000, '🍗'),
      FoodItem('shrimp-burger', '슈림프버거', 5700, '🍤'),
      FoodItem('bulgogi', '불고기버거', 4000, '🥩'),
      FoodItem('cheeseburger', '치즈버거', 3500, '🧀'),
    ],
  );

  static const mcdonalds = FastfoodBrand(
    id: 'mcdonalds',
    name: '맥도날드',
    color: Color(0xFFB3171B),
    onColor: Color(0xFFFFD23F),
    burgers: [
      FoodItem('bigmac', '빅맥', 5500, '🍔'),
      FoodItem('shanghai', '맥스파이시 상하이 버거', 5700, '🌶️'),
      FoodItem('bulgogi', '불고기 버거', 3600, '🥩'),
      FoodItem('qpc', '쿼터파운더 치즈', 6300, '🧀'),
      FoodItem('double-qpc', '더블 쿼터파운더 치즈', 8300, '🍔'),
      FoodItem('burger-1955', '1955 버거', 6800, '🍔'),
      FoodItem('mccrispy', '맥크리스피 클래식 버거', 6700, '🍗'),
      FoodItem('mcchicken', '맥치킨', 4000, '🍗'),
      FoodItem('shrimp-beef', '슈비 버거', 6200, '🍤'),
      FoodItem('shrimp', '슈슈 버거', 5200, '🍤'),
      FoodItem('bacon-tomato', '베이컨 토마토 디럭스', 6500, '🥓'),
      FoodItem('cheeseburger', '치즈버거', 3200, '🧀'),
      FoodItem('double-bulgogi', '더블 불고기 버거', 5000, '🥩'),
    ],
  );

  static const lotteria = FastfoodBrand(
    id: 'lotteria',
    name: '롯데리아',
    color: Color(0xFFC8102E),
    onColor: Color(0xFFFFFFFF),
    burgers: [
      FoodItem('bulgogi', '불고기버거', 4700, '🥩'),
      FoodItem('shrimp', '새우버거', 4700, '🍤'),
      FoodItem('hanwoo', '한우불고기버거', 8400, '🐂'),
      FoodItem('teri', '데리버거', 3800, '🍔'),
      FoodItem('chicken', '치킨버거', 4500, '🍗'),
      FoodItem('classic-cheese', '클래식치즈버거', 5700, '🧀'),
      FoodItem('mozzarella', '모짜렐라 인 더 버거', 7200, '🧀'),
      FoodItem('hot-crispy', '핫크리스피치킨버거', 5500, '🌶️'),
      FoodItem('square-shrimp', '리아 사각새우 더블', 6900, '🍤'),
      FoodItem('trex', '티렉스버거', 5500, '🍗'),
      FoodItem('double-x2', '더블X2 버거', 7600, '🍔'),
      FoodItem('miracle', '리아 미라클버거', 5400, '🌱'),
      FoodItem('bibim-rice', '전주비빔라이스버거', 6600, '🍚'),
    ],
  );

  static const all = [burgerking, mcdonalds, lotteria];

  static FastfoodBrand? byId(String? id) {
    for (final b in all) {
      if (b.id == id) return b;
    }
    return null;
  }

  FoodItem? burger(String? id) {
    for (final b in burgers) {
      if (b.id == id) return b;
    }
    return null;
  }
}

/// 세트의 사이드. 맨 앞이 세트에 처음부터 들어 있는 것.
const List<FoodItem> fastfoodSides = [
  FoodItem('fries', '감자튀김', 2300, '🍟'),
  FoodItem('cheesesticks', '치즈스틱', 2800, '🧀', extra: 500),
  FoodItem('nuggets', '너겟', 3000, '🍗', extra: 700),
];

/// 세트의 음료. 맨 앞이 세트에 처음부터 들어 있는 것.
const List<FoodItem> fastfoodDrinks = [
  FoodItem('cola', '콜라', 2000, '🥤'),
  FoodItem('cider', '사이다', 2000, '🥤'),
  FoodItem('zero', '제로콜라', 2000, '🥤'),
  FoodItem('coffee', '아메리카노', 2300, '☕', extra: 300),
];

FoodItem? _find(List<FoodItem> list, String? id) {
  for (final i in list) {
    if (i.id == id) return i;
  }
  return null;
}

FoodItem? fastfoodSide(String? id) => _find(fastfoodSides, id);
FoodItem? fastfoodDrink(String? id) => _find(fastfoodDrinks, id);

/// 세트로 바꾸면 더 내는 돈, 라지 세트로 키우면 더 내는 돈.
const int fastfoodSetExtra = 2000;
const int fastfoodLargeExtra = 700;

/// 담은 것 한 줄. 버거는 단품이거나 세트(사이드·음료 포함)다.
class FastfoodLine {
  FastfoodLine({
    required this.burger,
    this.set = false,
    this.large = false,
    this.side,
    this.drink,
    this.quantity = 1,
  });

  final FoodItem burger;
  final bool set;

  /// 라지 세트로 키웠는지. 키오스크가 권하지만 미션은 늘 보통 크기다.
  final bool large;
  final FoodItem? side;
  final FoodItem? drink;
  int quantity;

  int get unitPrice =>
      burger.price +
      (set ? fastfoodSetExtra + (side?.extra ?? 0) + (drink?.extra ?? 0) : 0) +
      (set && large ? fastfoodLargeExtra : 0);
  int get total => unitPrice * quantity;

  /// 예) "빅맥 세트", "와퍼 단품"
  String get title => '${burger.name} ${set ? (large ? '라지 세트' : '세트') : '단품'}';

  /// 예) "감자튀김 · 콜라". 단품이면 빈 글.
  String get detail => set ? '${side?.name ?? ''} · ${drink?.name ?? ''}' : '';
}

/// 패스트푸드 주문.
class FastfoodOrder {
  FastfoodOrder(this.brand);

  final FastfoodBrand brand;

  /// 포장인지. 아직 고르지 않았으면 null.
  bool? takeOut;
  final List<FastfoodLine> cart = [];

  /// 고른 결제 방법. 결제하기 전이면 null.
  PayMethod? pay;

  int get totalPrice => cart.fold(0, (s, l) => s + l.total);
  int get totalCount => cart.fold(0, (s, l) => s + l.quantity);

  /// 서버에 보내는 '한 일'. 버거 하나만 한 개 담았을 때만 미션 정답과 견줄 수 있다.
  /// 가게|매장·포장|버거|세트 여부|사이드|음료
  String get answer {
    if (cart.length != 1 || cart.single.quantity != 1) return 'many';
    final l = cart.single;
    return [
      brand.id,
      takeOut == true ? 'TAKE_OUT' : 'DINE_IN',
      l.burger.id,
      l.set ? (l.large ? '1L' : '1') : '0',
      l.set ? (l.side?.id ?? '-') : '-',
      l.set ? (l.drink?.id ?? '-') : '-',
    ].join('|');
  }

  /// [goal] 미션에 보낼 '한 일'. 미션이 결제 방법까지 정했으면 고른 결제 방법을 끝에 붙인다.
  /// (결제 방법을 정하지 않던 예전 미션의 정답에는 그 칸이 없어서 붙이지 않는다.)
  String answerFor(FastfoodGoal? goal) {
    final base = answer;
    if (goal?.pay == null || base == 'many') return base;
    return '$base|${pay?.code ?? '-'}';
  }
}

/// 패스트푸드 미션 정답.
class FastfoodGoal {
  const FastfoodGoal({
    required this.brand,
    required this.takeOut,
    required this.burger,
    this.set = false,
    this.side,
    this.drink,
    this.pay,
  });

  final String brand;
  final bool takeOut;
  final String burger;
  final bool set;

  /// 세트의 사이드·음료. 단품이면 null.
  final String? side;
  final String? drink;

  /// 써야 하는 결제 방법. null이면 아무거나 괜찮다(결제 방법을 정하지 않던 예전 미션).
  final PayMethod? pay;
}

/// 패스트푸드 미션 채점. 단계 이름은 화면 위 단계 줄(가게, 방법, 메뉴, 확인, 결제)과 같다.
MissionGrade? gradeFastfoodMission(
  Mission mission,
  FastfoodOrder order,
  int sec,
) {
  final goal = mission.fastfoodGoal;
  if (goal == null) return null;
  final reasons = <String>[];
  final wrong = <String>[];
  final brand = FastfoodBrand.byId(goal.brand);
  if (order.brand.id != goal.brand) {
    reasons.add('${brand?.name ?? goal.brand}에서 주문해야 해요.');
    wrong.add('가게');
  }
  if (order.takeOut != goal.takeOut) {
    reasons.add(goal.takeOut ? '"포장"을 골라야 해요.' : '"매장에서 식사"를 골라야 해요.');
    wrong.add('방법');
  }
  final burgerName = brand?.burger(goal.burger)?.name ?? goal.burger;
  final want = '$burgerName ${goal.set ? '세트' : '단품'}';
  if (order.cart.length != 1 || order.cart.single.quantity != 1) {
    reasons.add('$want 1개만 담아야 해요. (지금 ${order.totalCount}개)');
    wrong.add('메뉴');
  } else {
    final l = order.cart.single;
    if (l.burger.id != goal.burger || l.set != goal.set) {
      reasons.add('$want 1개를 담아야 해요. (지금 ${l.title})');
      wrong.add('메뉴');
    } else if (l.set) {
      if (l.large) {
        reasons.add('라지 세트로 키우지 말고 보통 세트로 주문해야 해요.');
        wrong.add('메뉴');
      }
      if (l.side?.id != goal.side) {
        reasons.add(
          '사이드는 ${fastfoodSide(goal.side)?.name ?? ''}이어야 해요. (지금 ${l.side?.name})',
        );
        wrong.add('메뉴');
      }
      if (l.drink?.id != goal.drink) {
        reasons.add(
          '음료는 ${fastfoodDrink(goal.drink)?.name ?? ''}이어야 해요. (지금 ${l.drink?.name})',
        );
        wrong.add('메뉴');
      }
    }
  }
  final pay = goal.pay;
  if (pay != null && order.pay != pay) {
    reasons.add(pay.wrongReason(order.pay));
    wrong.add('결제');
  }
  _checkLimit(mission, sec, reasons);
  return MissionGrade(reasons: reasons, elapsedSec: sec, wrongSteps: wrong);
}

// ───────────────────────── 영화관 ─────────────────────────

/// 상영작 한 편. [fromPublicData]면 KOBIS 박스오피스에서 받은 것이다.
class Movie {
  const Movie(
    this.rank,
    this.title, {
    this.audience = 0,
    this.fromPublicData = false,
    this.posterUrl,
    this.runtimeMinutes = 120,
    this.runtimeEstimated = true,
    this.hall,
    this.showDate,
    this.screenings = const [],
  });

  final int rank;
  final String title;

  /// 누적 관객 수. 모르면 0.
  final int audience;
  final bool fromPublicData;
  final String? posterUrl;
  final int runtimeMinutes;
  final bool runtimeEstimated;
  final int? hall;
  final String? showDate;
  final List<CinemaScreening> screenings;

  static String? _posterUrl(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.authority != 'image.tmdb.org' ||
        !uri.path.startsWith('/t/p/') ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return value;
  }

  factory Movie.fromJson(Map<String, dynamic> json) => Movie(
    json['rank'] as int? ?? 0,
    json['title'] as String,
    audience: (json['audience'] as num?)?.toInt() ?? 0,
    fromPublicData: json['source'] == 'kobis',
    posterUrl: _posterUrl(json['posterUrl']),
    runtimeMinutes: json['runtimeMinutes'] as int? ?? 120,
    runtimeEstimated: json['runtimeEstimated'] as bool? ?? true,
    hall: json['hall'] as int?,
    showDate: json['showDate'] as String?,
    screenings: [
      for (final item in json['screenings'] as List? ?? const [])
        CinemaScreening.fromJson(item as Map<String, dynamic>),
    ],
  );

  /// 구버전 응답이나 오프라인 연습에서만 공통 시간표를 이용한다.
  Movie withPracticeTimes(DateTime day, List<String> times) => Movie(
    rank,
    title,
    audience: audience,
    fromPublicData: fromPublicData,
    posterUrl: posterUrl,
    runtimeMinutes: runtimeMinutes,
    runtimeEstimated: runtimeEstimated,
    hall: hall ?? rank,
    showDate: day.toIso8601String().substring(0, 10),
    screenings: [
      for (final time in times)
        CinemaScreening.practice(day, time, runtimeMinutes),
    ],
  );

  DateTime startsAt(CinemaScreening show) =>
      DateTime.parse('${showDate}T${show.time}:00+09:00');

  bool canBook(CinemaScreening show, DateTime now) =>
      show.available && startsAt(show).isAfter(now);
}

/// 서버에 못 붙었을 때 쓰는 상영작과 내장 미션용 고정 시각.
const List<Movie> builtinMovies = [
  Movie(1, '국제시장'),
  Movie(2, '명량'),
  Movie(3, '극한직업'),
  Movie(4, '7번방의 선물'),
  Movie(5, '광해, 왕이 된 남자'),
  Movie(6, '변호인'),
  Movie(7, '베테랑'),
  Movie(8, '암살'),
  Movie(9, '택시운전사'),
  Movie(10, '신과함께-죄와 벌'),
];
const List<String> builtinShowTimes = [
  '10:20',
  '12:50',
  '15:20',
  '17:50',
  '20:20',
];

/// 서버가 정한 회차별 연습 요금. 금액 단위는 원이다.
class CinemaScreening {
  const CinemaScreening({
    required this.time,
    required this.endTime,
    required this.available,
    required this.priceType,
    required this.adultPrice,
    required this.teenPrice,
    required this.seniorPrice,
  });

  final String time;
  final String endTime;
  final bool available;
  final String priceType;
  final int adultPrice;
  final int teenPrice;
  final int seniorPrice;

  int total(int adults, int teens, int seniors) =>
      adults * adultPrice + teens * teenPrice + seniors * seniorPrice;

  factory CinemaScreening.fromJson(Map<String, dynamic> json) =>
      CinemaScreening(
        time: json['time'] as String,
        endTime: json['endTime'] as String,
        available: json['available'] as bool,
        priceType: json['priceType'] as String,
        adultPrice: json['adultPrice'] as int,
        teenPrice: json['teenPrice'] as int,
        seniorPrice: json['seniorPrice'] as int,
      );

  /// 서버 응답이 없을 때만 같은 기준으로 계산한다. [day]는 한국 달력 날짜다.
  factory CinemaScreening.practice(DateTime day, String time, int runtime) {
    final monthDay = day.month * 100 + day.day;
    final weekend = day.weekday >= DateTime.friday ||
        _fixedHolidays.contains(monthDay) ||
        _variableHolidays.contains(day.year * 10000 + monthDay);
    final early = time.compareTo('11:00') <= 0;
    final minutes = int.parse(time.substring(0, 2)) * 60 +
        int.parse(time.substring(3)) + runtime;
    final endHour = (minutes ~/ 60 % 24).toString().padLeft(2, '0');
    final endMinute = (minutes % 60).toString().padLeft(2, '0');
    return CinemaScreening(
      time: time,
      endTime: '$endHour:$endMinute',
      available: true,
      priceType: early ? '조조' : '일반',
      adultPrice: (early ? 10000 : 13000) + (weekend ? 1000 : 0),
      teenPrice: early ? 8000 : (weekend ? 11000 : 10000),
      seniorPrice: 7000,
    );
  }

  String get endLabel => endTime.compareTo(time) < 0 ? '다음 날 $endTime' : endTime;

  // 오프라인 연습에서 금~일 외에 주말 요금을 적용하는 공휴일.
  static const _fixedHolidays = {
    101, 301, 501, 505, 606, 717, 815, 1003, 1009, 1225,
  };
  static const _variableHolidays = {
    20260216, 20260217, 20260218, 20260302, 20260524, 20260525, 20260603,
    20260817, 20260924, 20260925, 20260926, 20261005,
    20270206, 20270207, 20270208, 20270209, 20270503, 20270513, 20270719,
    20270816, 20270914, 20270915, 20270916, 20271004, 20271011, 20271227,
  };
}

/// "15:20" → "오후 3시 20분"
String showTimeText(String hhmm) {
  final h = int.parse(hhmm.substring(0, 2));
  final m = int.parse(hhmm.substring(3));
  final hour = h % 12 == 0 ? 12 : h % 12;
  return '${h < 12 ? '오전' : '오후'} $hour시${m == 0 ? '' : ' $m분'}';
}

/// 영화 예매 진행 중인 선택값.
class CinemaBooking {
  Movie? movie;
  String? time;
  int adults = 1;
  int teens = 0;
  int seniors = 0;
  final List<String> seats = [];

  /// 결제 화면에서 고른 결제 방법. 아직 내지 않았거나, 미션이 정하지 않는 수단
  /// (QR 간편결제, 영화관람권)으로 냈으면 null.
  PayMethod? pay;

  /// 결제 화면에서 누른 결제 수단의 이름(예: "QR 간편결제"). 아직 내지 않았으면 null.
  String? payLabel;

  int get people => adults + teens + seniors;
  CinemaScreening? get screening =>
      movie?.screenings.where((show) => show.time == time).firstOrNull;
  int get totalPrice => screening?.total(adults, teens, seniors) ?? 0;

  /// 예) "일반 1명 · 경로 2명"
  String get peopleText => [
    if (adults > 0) '일반 $adults명',
    if (teens > 0) '청소년 $teens명',
    if (seniors > 0) '경로 $seniors명',
  ].join(' · ');

  /// 서버에 보내는 '한 일'. 영화 제목|상영 시각|일반|청소년|경로
  String get answer =>
      [movie?.title ?? '', time ?? '', adults, teens, seniors].join('|');

  /// 미션이 좌석이나 결제 방법까지 정했으면 그 값을 뒤에 붙인다(서버의 정답과 같은 모양).
  /// 결제 방법을 정하지 않은 예전 서버의 미션에는 붙이지 않는다.
  String answerFor(CinemaGoal? goal) {
    var text = answer;
    if (goal?.serverChecksSeats == true) {
      final selected = seats.toList()..sort();
      text = '$text|${selected.join(',')}';
    }
    if (goal?.pay != null) text = '$text|${pay?.code ?? '-'}';
    return text;
  }
}

/// 영화관 미션 정답.
class CinemaGoal {
  const CinemaGoal({
    required this.movie,
    required this.time,
    this.showDate,
    this.hall,
    this.totalPrice,
    this.seats = const [],
    this.serverChecksSeats = false,
    this.adults = 0,
    this.teens = 0,
    this.seniors = 0,
    this.pay,
  });

  final String movie;
  final String time;

  /// 결제 화면에서 골라야 하는 결제 방법. null이면 아무거나 괜찮다(예전 서버의 미션).
  final PayMethod? pay;
  final String? showDate;
  final int? hall;
  final int? totalPrice;
  final List<String> seats;
  final bool serverChecksSeats;
  final int adults;
  final int teens;
  final int seniors;

  String get peopleText => [
    if (adults > 0) '일반 $adults명',
    if (teens > 0) '청소년 $teens명',
    if (seniors > 0) '경로 $seniors명',
  ].join(' · ');
}

/// 영화관 미션 채점. 단계 이름은 화면 위 단계 줄(영화, 시간, 인원, 좌석, 결제)과 같다.
MissionGrade? gradeCinemaMission(Mission mission, CinemaBooking b, int sec) {
  final goal = mission.cinemaGoal;
  if (goal == null) return null;
  final reasons = <String>[];
  final wrong = <String>[];
  if (b.movie?.title != goal.movie) {
    reasons.add("'${goal.movie}'를 골라야 해요. (고른 영화: ${b.movie?.title ?? '없음'})");
    wrong.add('영화');
  }
  if (b.time != goal.time) {
    reasons.add(
      '${showTimeText(goal.time)} 상영이어야 해요.'
      '${b.time == null ? '' : ' (고른 시각: ${showTimeText(b.time!)})'}',
    );
    wrong.add('시간');
  }
  if (b.adults != goal.adults ||
      b.teens != goal.teens ||
      b.seniors != goal.seniors) {
    reasons.add('${goal.peopleText}이어야 해요. (지금 ${b.peopleText})');
    wrong.add('인원');
  }
  if (goal.seats.isNotEmpty &&
      (b.seats.length != goal.seats.length || !goal.seats.every(b.seats.contains))) {
    reasons.add('미션 좌석 ${goal.seats.join(', ')}을 골라 주세요. '
        '(고른 좌석: ${b.seats.isEmpty ? '없음' : b.seats.join(', ')})');
    wrong.add('좌석');
  }
  final pay = goal.pay;
  if (pay != null && b.pay != pay) {
    reasons.add(
      '결제는 ${pay.by} 해야 해요. '
      '(고른 것: ${b.payLabel ?? b.pay?.label ?? '없음'})',
    );
    wrong.add('결제');
  }
  _checkLimit(mission, sec, reasons);
  return MissionGrade(reasons: reasons, elapsedSec: sec, wrongSteps: wrong);
}

// ───────────────────────── 공항 ─────────────────────────

/// 출발편 하나. [fromPublicData]면 인천공항 운항현황에서 받은 것이다.
class Flight {
  const Flight(
    this.flightId,
    this.airline,
    this.destination,
    this.departTime, {
    this.gate = '',
    this.terminal = '',
    this.fromPublicData = false,
  });

  final String flightId;
  final String airline;
  final String destination;

  /// 출발 예정 시각 HH:mm
  final String departTime;
  final String gate;
  final String terminal;
  final bool fromPublicData;

  factory Flight.fromJson(Map<String, dynamic> json) => Flight(
    json['flightId'] as String,
    json['airline'] as String? ?? '',
    json['destination'] as String,
    json['departTime'] as String,
    gate: json['gate'] as String? ?? '',
    terminal: json['terminal'] as String? ?? '',
    fromPublicData: json['source'] == 'incheon',
  );

  /// 탑승 시작 시각(출발 30분 전).
  String get boardingTime {
    final h = int.parse(departTime.substring(0, 2));
    final m = int.parse(departTime.substring(3));
    final t = (h * 60 + m - 30 + 24 * 60) % (24 * 60);
    return '${(t ~/ 60).toString().padLeft(2, '0')}:${(t % 60).toString().padLeft(2, '0')}';
  }
}

/// 서버에 못 붙었을 때 쓰는 출발편(서버에 넣어 둔 목록과 같다).
const List<Flight> builtinFlights = [
  Flight('KE703', '대한항공', '도쿄/나리타', '10:10', gate: '253', terminal: 'T2'),
  Flight('OZ102', '아시아나항공', '도쿄/나리타', '09:00', gate: '112', terminal: 'T1'),
  Flight('7C1302', '제주항공', '오사카/간사이', '11:25', gate: '104', terminal: 'T1'),
  Flight('LJ263', '진에어', '후쿠오카', '12:40', gate: '235', terminal: 'T2'),
  Flight('KE651', '대한항공', '방콕', '17:20', gate: '248', terminal: 'T2'),
  Flight('OZ741', '아시아나항공', '방콕', '18:30', gate: '118', terminal: 'T1'),
  Flight('TW251', '티웨이항공', '다낭', '20:05', gate: '126', terminal: 'T1'),
  Flight('KE081', '대한항공', '뉴욕', '10:00', gate: '251', terminal: 'T2'),
];

/// 자리 글자(A~F)가 창가인지 통로인지. 한 줄은 A B C | D E F 이다.
/// 창가 window(A, F), 통로 aisle(C, D), 가운데 middle(B, E).
String seatKind(String seat) {
  final col = seat.substring(seat.length - 1);
  if (col == 'A' || col == 'F') return 'window';
  if (col == 'C' || col == 'D') return 'aisle';
  return 'middle';
}

String seatKindName(String kind) => switch (kind) {
  'window' => '창가 자리',
  'aisle' => '통로 자리',
  _ => '가운데 자리',
};

/// 셀프 체크인 진행 중인 선택값.
class CheckIn {
  Flight? flight;

  /// 고른 자리(예: 23A). 아직 고르지 않았으면 null.
  String? seat;
  int bags = 0;

  /// 부칠 수 없는 물건 안내를 읽고 확인했는지.
  bool agreed = false;

  /// 본인 확인을 한 방법(passport / booking / eticket). 아직 안 했으면 null.
  String? idMethod;

  /// 서버에 보내는 '한 일'. 미션이 자리를 정하지 않았으면 자리는 "-"로 적는다.
  /// 편명|좌석 위치|부칠 짐 수, 미션이 본인 확인 방법을 정했으면 뒤에 |방법.
  String answerFor(AirportGoal goal) => [
    flight?.flightId ?? '',
    goal.seat == null ? '-' : (seat == null ? '' : seatKind(seat!)),
    bags,
    if (goal.idMethod != null) idMethod ?? '',
  ].join('|');
}

/// 본인 확인 방법 이름.
String idMethodName(String method) => switch (method) {
  'booking' => '예약번호',
  'eticket' => '전자항공권 번호',
  _ => '여권',
};

/// 예약 확인증(e-티켓)에 적힌 번호. 예약번호는 영문·숫자 6자리, 전자항공권 번호는 숫자 13자리.
class AirportBooking {
  const AirportBooking(this.bookingRef, this.eticketNo);

  final String bookingRef;
  final String eticketNo;

  /// 헷갈리는 글자(O·0, I·1)는 뺀다. 서버(ExtraMissionGenerator)와 같다.
  static const _refChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// 전자항공권 번호 앞 3자리(항공사 번호). 모르는 항공사면 아무 세 자리.
  static const _ticketPrefix = {
    'KE': '180',
    'OZ': '988',
    '7C': '806',
    'LJ': '718',
    'TW': '722',
    'BX': '982',
    'RS': '761',
  };

  /// 테스트에서 번호를 고정할 때 쓴다. null이면 매번 새로 만든다.
  static AirportBooking? pinned;

  static final Random _random = Random();

  /// 연습할 때마다 새 예약 확인증 번호를 만든다. [airline]은 편명 앞 두 글자(KE 등).
  static AirportBooking random([String? airline]) {
    final fixed = pinned;
    if (fixed != null) return fixed;
    final ref = [
      for (var i = 0; i < 6; i++) _refChars[_random.nextInt(_refChars.length)],
    ].join();
    final prefix =
        _ticketPrefix[airline] ?? '${100 + _random.nextInt(900)}';
    final rest = [for (var i = 0; i < 10; i++) _random.nextInt(10)].join();
    return AirportBooking(ref, '$prefix$rest');
  }
}

/// 공항 미션 정답.
class AirportGoal {
  const AirportGoal({
    required this.flightId,
    required this.destination,
    this.seat,
    this.bags = 0,
    this.flight,
    this.idMethod,
    this.booking,
  });

  final String flightId;
  final String destination;

  /// 본인 확인을 해야 하는 방법(passport / booking / eticket). 아무 방법이나 괜찮으면 null.
  final String? idMethod;

  /// 서버가 미션마다 만든 예약 확인증 번호. 앱에 넣어 둔 미션이면 null(키오스크가 새로 만든다).
  final AirportBooking? booking;

  /// 서버가 미션을 만들 때 고른 그 편(항공사·출발 시각·탑승구). 앱에 넣어 둔 미션이면 null.
  /// 미션을 받은 뒤 그 편의 체크인이 끝나 오늘 목록에서 빠져도 같은 편을 보여 줄 때 쓴다.
  final Flight? flight;

  /// 골라야 하는 자리 위치(window / aisle). 아무 자리나 괜찮으면 null.
  final String? seat;
  final int bags;
}

/// 공항 미션 채점. 단계 이름은 화면 위 단계 줄(항공사, 본인 확인, 항공편, 좌석, 수하물, 탑승권)과 같다.
MissionGrade? gradeAirportMission(Mission mission, CheckIn c, int sec) {
  final goal = mission.airportGoal;
  if (goal == null) return null;
  final reasons = <String>[];
  final wrong = <String>[];
  if (c.flight?.flightId != goal.flightId) {
    reasons.add(
      '${goal.destination} 가는 ${goal.flightId}편을 골라야 해요. (고른 편: ${c.flight?.flightId ?? '없음'})',
    );
    wrong.add('항공편');
  }
  if (goal.idMethod != null && c.idMethod != goal.idMethod) {
    reasons.add(
      '본인 확인은 ${idMethodName(goal.idMethod!)}(으)로 해야 해요.'
      '${c.idMethod == null ? '' : ' (한 방법: ${idMethodName(c.idMethod!)})'}',
    );
    wrong.add('본인 확인');
  }
  if (goal.seat != null && (c.seat == null || seatKind(c.seat!) != goal.seat)) {
    reasons.add(
      '${seatKindName(goal.seat!)}를 골라야 해요.'
      '${c.seat == null ? '' : ' (고른 자리 ${c.seat}는 ${seatKindName(seatKind(c.seat!))})'}',
    );
    wrong.add('좌석');
  }
  if (c.bags != goal.bags) {
    reasons.add(
      '부칠 짐은 ${goal.bags == 0 ? '없어야' : '${goal.bags}개여야'} 해요. (지금 ${c.bags}개)',
    );
    wrong.add('수하물');
  }
  _checkLimit(mission, sec, reasons);
  return MissionGrade(reasons: reasons, elapsedSec: sec, wrongSteps: wrong);
}

void _checkLimit(Mission mission, int sec, List<String> reasons) {
  final limit = mission.timeLimitSec;
  if (limit != null && sec > limit) {
    reasons.add('제한 시간 ${limit ~/ 60}분을 넘겼어요.');
  }
}
