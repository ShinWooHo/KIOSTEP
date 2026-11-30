import '../data/models.dart';

/// 음성 인식 문장에서 화면 선택값을 찾아내는 도우미.
/// 예) "서울에서 출발" → 서울, "내일 어른 두 명" → 내일, 어른 2
class VoiceMatch {
  VoiceMatch._();

  static String _clean(String s) => s.replaceAll(RegExp(r'\s+'), '');

  static const _numPattern = r'(\d+|하나|한|둘|두|셋|세|넷|네|다섯|여섯|일곱|여덟|아홉)';
  static const _numWords = {
    '하나': 1, '한': 1, '둘': 2, '두': 2, '셋': 3, '세': 3, '넷': 4, '네': 4,
    '다섯': 5, '여섯': 6, '일곱': 7, '여덟': 8, '아홉': 9,
  };
  static int? _num(String s) => int.tryParse(s) ?? _numWords[s];

  /// 문장에 들어 있는 단어 중 하나라도 있으면 true
  static bool hasAny(String heard, List<String> words) {
    final text = _clean(heard);
    return words.any(text.contains);
  }

  /// 한 글자씩 읽은 숫자. "공"과 "영"은 0.
  static const _spokenDigits = {
    '공': '0', '영': '0', '일': '1', '이': '2', '삼': '3', '사': '4',
    '오': '5', '육': '6', '륙': '6', '칠': '7', '팔': '8', '구': '9',
  };

  /// 번호를 부른 말을 숫자 글자로 바꾼다(생년월일, 전화번호를 누를 때).
  /// "550312", "오오공삼일이", "5 5 0 3 1 2" → "550312". 번호가 아니면 빈 글자.
  /// "생년월일"처럼 숫자로 읽히는 글자가 섞인 보통 말을 번호로 잘못 듣지 않게,
  /// 말 전체가 숫자로만 되어 있을 때만 번호로 본다.
  static String digits(String heard) {
    final text = _clean(heard).replaceAll(RegExp(r'[-.,]|번$'), '');
    final out = StringBuffer();
    for (final ch in text.split('')) {
      final d = RegExp(r'\d').hasMatch(ch) ? ch : _spokenDigits[ch];
      if (d == null) return '';
      out.write(d);
    }
    return out.toString();
  }

  /// "두 잔", "3개", "하나" → 2, 3, 1. 수량을 말하지 않았으면 null.
  static int? quantity(String heard) {
    final text = _clean(heard);
    final m = RegExp('$_numPattern(잔|개|명|장)').firstMatch(text);
    if (m != null) return _num(m.group(1)!);
    return null;
  }

  /// [names] 가운데 문장에 들어 있는 것의 자리. 여러 개가 들어 있으면 가장 긴 이름
  /// (예: "아이스 카페라떼"는 "라떼"보다 "카페라떼"). 없으면 -1.
  /// 띄어쓰기는 보지 않는다.
  static int bestName(String heard, List<String> names) {
    final text = _clean(heard);
    var best = -1;
    var bestLength = 0;
    for (var i = 0; i < names.length; i++) {
      final name = _clean(names[i]);
      if (name.isEmpty || !text.contains(name)) continue;
      if (name.length > bestLength) {
        best = i;
        bestLength = name.length;
      }
    }
    return best;
  }

  /// 문장에서 가장 먼저 나온 역. "서울역이요", "서울에서 출발" → 서울
  static Station? station(String heard, List<Station> stations, {Station? exclude}) {
    final text = _clean(heard);
    Station? best;
    var bestPos = 1 << 30;
    for (final s in stations) {
      if (s.id == exclude?.id) continue;
      final pos = text.indexOf(s.name);
      if (pos < 0) continue;
      if (pos < bestPos || (pos == bestPos && s.name.length > best!.name.length)) {
        best = s;
        bestPos = pos;
      }
    }
    return best;
  }

  /// "오늘", "내일", "모레", "20일", "금요일" → [days] 중 하나
  static DateTime? date(String heard, List<DateTime> days) {
    final text = _clean(heard);
    if (text.contains('모레')) return days.length > 2 ? days[2] : null;
    if (text.contains('내일')) return days.length > 1 ? days[1] : null;
    if (text.contains('오늘')) return days.first;
    final m = RegExp(r'(\d{1,2})일').firstMatch(text);
    if (m != null) {
      final day = int.parse(m.group(1)!);
      for (final d in days) {
        if (d.day == day) return d;
      }
    }
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    for (var i = 0; i < 7; i++) {
      if (text.contains('${weekdays[i]}요일')) {
        for (final d in days) {
          if (d.weekday == i + 1) return d;
        }
      }
    }
    return null;
  }

  /// "어른 두 명 어린이 한 명" → (2, 1, null). 구분 없이 "두 명"이면 어른으로.
  static ({int? adults, int? children, int? seniors}) people(String heard) {
    final text = _clean(heard);
    int? find(String words) {
      final m = RegExp('($words)$_numPattern').firstMatch(text);
      return m == null ? null : _num(m.group(2)!);
    }

    var adults = find('어른|성인|대인');
    final children = find('어린이|아이|소인');
    final seniors = find('경로|어르신|노인');
    if (adults == null && children == null && seniors == null) {
      final m = RegExp('$_numPattern명').firstMatch(text);
      if (m != null) adults = _num(m.group(1)!);
    }
    return (adults: adults, children: children, seniors: seniors);
  }

  /// "9시 20분", "오후 2시", "9시 반", "1003번 열차", "첫 번째", "2번" → 열차
  static Train? train(String heard, List<Train> trains) {
    final text = _clean(heard);

    // 1) 시간
    final time = RegExp(r'(\d{1,2})시(\d{1,2}분|반)?').firstMatch(text);
    if (time != null) {
      var h = int.parse(time.group(1)!);
      if (text.contains('오후') && h < 12) h += 12;
      final minPart = time.group(2);
      final hh = h.toString().padLeft(2, '0');
      if (minPart != null) {
        final mm = minPart == '반'
            ? '30'
            : minPart.replaceAll('분', '').padLeft(2, '0');
        for (final t in trains) {
          if (t.departTime == '$hh:$mm') return t;
        }
      }
      for (final t in trains) {
        if (t.departTime.startsWith('$hh:')) return t;
      }
    }

    // 2) 열차 번호 (3자리 이상)
    for (final m in RegExp(r'\d{3,}').allMatches(text)) {
      final n = int.parse(m.group(0)!);
      for (final t in trains) {
        if (int.tryParse(t.number) == n) return t;
      }
    }

    // 3) 순서
    const ordinals = {'첫': 1, '두': 2, '세': 3, '네': 4, '다섯': 5};
    final o = RegExp(r'(\d+|첫|두|세|네|다섯)번').firstMatch(text);
    if (o != null) {
      final idx = int.tryParse(o.group(1)!) ?? ordinals[o.group(1)!]!;
      if (idx >= 1 && idx <= trains.length) return trains[idx - 1];
    }
    return null;
  }
}