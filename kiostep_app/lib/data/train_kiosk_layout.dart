import 'dart:math';

/// 연습할 때 '지금 계신 곳'(출발역).
///
/// 실제 발매기는 놓인 역에서 떠나는 표를 팔므로 출발역을 고르지 않는다.
/// 그래서 연습에서는 발매기를 열 때마다 아래 역 가운데 하나로 바꾸어(바로 전과 다른 역)
/// 여러 역에서 표를 사 보게 한다. 미션을 할 때는 미션이 정한 출발역을 쓴다.
/// 서버 시간표에서 여러 역으로 가는 열차가 있는 역만 넣었다(강릉·광주송정은 갈 곳이 2~3곳뿐이라 뺐다).
class TrainPracticeStation {
  static const List<String> names = ['서울', '용산', '수원', '대전', '동대구', '부산'];

  static final Random _random = Random();
  static String? _last;

  /// 시험에서 역을 고정할 때 쓴다. null이면 매번 새로 뽑는다.
  static String? pinned;

  /// 이번 연습의 출발역 이름을 뽑는다. 바로 전과 다른 역이 나온다.
  static String next() {
    final fixed = pinned;
    if (fixed != null) return fixed;
    while (true) {
      final name = names[_random.nextInt(names.length)];
      if (name == _last) continue;
      return _last = name;
    }
  }
}

/// 도착역을 찾는 단추(주요 역 · 가나다 · ㄱ~ㅎ)가 놓이는 자리.
enum StationNav { top, side }

/// 역 단추 모양. 격자는 가운데 글씨, 목록은 왼쪽 글씨에 아이콘이 붙는다.
enum StationDisplay { grid, list }

/// 열차 고르기 모양. 카드는 열차마다 큰 칸, 시간표는 줄로 나눈 표.
enum TrainDisplay { cards, table }

/// 기차 승차권 발매기 화면 구성 한 벌.
///
/// 실제 역마다 발매기 생김새가 다르므로, 승차권 사기를 누를 때마다
/// [TrainKioskLayout.next]로 새 구성을 뽑아 표가 나올 때까지 그대로 쓴다.
/// 바뀌는 것은 도착역 찾기 단추 자리(위/왼쪽), 역 단추 모양(격자/목록),
/// 열차 고르기 모양(카드/시간표), 고른 내용 줄 자리(위/아래)다.
/// 글씨 크기와 버튼 크기는 바꾸지 않는다(고령층 가독성 유지).
class TrainKioskLayout {
  const TrainKioskLayout({
    required this.stationNav,
    required this.stationStyle,
    required this.trainStyle,
    required this.summaryBottom,
  });

  final StationNav stationNav;
  final StationDisplay stationStyle;
  final TrainDisplay trainStyle;

  /// true면 고른 내용 줄과 "처음으로"가 아래(확인 버튼 위)에 나온다.
  final bool summaryBottom;

  /// 기본 구성(지금까지의 모습).
  static const TrainKioskLayout standard = TrainKioskLayout(
    stationNav: StationNav.top,
    stationStyle: StationDisplay.grid,
    trainStyle: TrainDisplay.cards,
    summaryBottom: false,
  );

  /// 나올 수 있는 구성 전부(시험용).
  static List<TrainKioskLayout> get all => [
    for (final n in StationNav.values)
      for (final s in StationDisplay.values)
        for (final t in TrainDisplay.values)
          for (final b in [false, true])
            TrainKioskLayout(
              stationNav: n,
              stationStyle: s,
              trainStyle: t,
              summaryBottom: b,
            ),
  ];

  static final Random _random = Random();
  static TrainKioskLayout? _last;

  /// 시험에서 구성을 고정할 때 쓴다. null이면 매번 새로 뽑는다.
  static TrainKioskLayout? pinned;

  /// 새 구성을 뽑는다. 바로 전 연습과는 화면 배치가 다르게 나온다.
  static TrainKioskLayout next() {
    final fixed = pinned;
    if (fixed != null) return fixed;
    final last = _last;
    while (true) {
      final layout = TrainKioskLayout(
        stationNav: StationNav.values[_random.nextInt(StationNav.values.length)],
        stationStyle:
            StationDisplay.values[_random.nextInt(StationDisplay.values.length)],
        trainStyle:
            TrainDisplay.values[_random.nextInt(TrainDisplay.values.length)],
        summaryBottom: _random.nextBool(),
      );
      if (last != null && layout.sameArrangement(last)) continue;
      return _last = layout;
    }
  }

  /// 화면 배치(찾기 단추 자리, 역 모양, 열차 모양)가 같은지. 고른 내용 줄 자리는 보지 않는다.
  bool sameArrangement(TrainKioskLayout other) =>
      stationNav == other.stationNav &&
      stationStyle == other.stationStyle &&
      trainStyle == other.trainStyle;

  @override
  String toString() =>
      'TrainKioskLayout(${stationNav.name}, ${stationStyle.name}, '
      '${trainStyle.name}, summaryBottom: $summaryBottom)';
}
