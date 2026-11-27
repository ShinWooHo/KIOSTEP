import 'package:material_ui/material_ui.dart';
import 'mission_tracker.dart';
import 'cafe_models.dart';
import 'models.dart';

enum MissionLevel {
  easy('쉬움', 1),
  normal('보통', 2),
  hard('어려움', 3);

  const MissionLevel(this.label, this.stars);
  final String label;
  final int stars;
}

class Mission {
  const Mission({
    required this.id,
    required this.type,
    required this.title,
    required this.goal,
    required this.level,
    this.timeLimitSec,
    this.hints = const [],
    this.cafeGoal,
    this.story,
    this.steps = const [],
  });

  final String id;
  final BusinessType type;
  final String title;

  /// 화면 위 미션 배너에 계속 보여 줄 목표 문장.
  final String goal;
  final MissionLevel level;

  /// 제한 시간(초). null이면 제한 없음.
  final int? timeLimitSec;
  final List<String> hints;

  /// 카페 미션의 정답(채점 기준). 없으면 채점하지 않는 미션이다.
  final CafeMissionGoal? cafeGoal;

  /// 미션에 곁들이는 짧은 이야기(예: "손주와 공원에 다녀오는 길이에요."). 없을 수 있다.
  /// 미션 소개 화면에만 보여 주고, 연습 중 배너에는 [goal]만 보인다.
  final String? story;

  /// [goal]을 한 줄씩 나눈 것(예: "따뜻한 녹차 1잔", "쿠키 2개", "포장해 가세요").
  /// 있으면 미션 소개 화면에서 긴 문장 대신 목록으로 보여 준다.
  final List<String> steps;
}

/// 카페 미션 정답: 매장/포장과 담아야 할 메뉴.
class CafeMissionGoal {
  const CafeMissionGoal({this.dining, required this.lines});

  /// 골라야 하는 매장/포장. null이면 아무거나 괜찮다.
  final DiningOption? dining;
  final List<CafeMissionLine> lines;
}

/// 카페 미션에서 담아야 할 메뉴 한 가지.
class CafeMissionLine {
  const CafeMissionLine(
      this.menuItemId,
      this.menuName,
      this.quantity, {
        this.temperature,
        this.size,
      });

  final String menuItemId;
  final String menuName;
  final int quantity;

  /// null이면 따뜻하게/차갑게 아무거나 괜찮다.
  final Temperature? temperature;

  /// null이면 사이즈는 아무거나 괜찮다.
  final CupSize? size;

  bool matches(CartItem c) =>
      c.item.id == menuItemId &&
          (temperature == null || c.temperature == temperature) &&
          (size == null || c.size == size);

  /// 예: "차갑게 카페라떼", "크게 아메리카노"
  String get label => [
    if (temperature != null) temperature!.label,
    if (size != null) size!.label,
    menuName,
  ].join(' ');
}

/// 채점 결과.
class MissionGrade {
  const MissionGrade({required this.reasons, required this.elapsedSec});

  /// 틀린 점들. 비어 있으면 성공.
  final List<String> reasons;
  final int elapsedSec;

  bool get success => reasons.isEmpty;
}

/// 카페 미션 채점. 담은 메뉴·수량·옵션, 매장/포장, 제한 시간을 본다.
/// 채점 기준이 없는 미션이면 null.
MissionGrade? gradeCafeMission(
    Mission mission,
    CafeOrder order,
    int elapsedSec,
    ) {
  final goal = mission.cafeGoal;
  if (goal == null) return null;

  final reasons = <String>[];
  if (goal.dining != null && order.dining != goal.dining) {
    reasons.add('"${goal.dining!.label}"를 골라야 해요.');
  }
  var wanted = 0;
  for (final line in goal.lines) {
    wanted += line.quantity;
    final got = order.cart
        .where(line.matches)
        .fold<int>(0, (sum, c) => sum + c.quantity);
    if (got != line.quantity) {
      reasons.add('${line.label} ${line.quantity}개가 있어야 해요. (지금 $got개)');
    }
  }
  // 미션에 없는 메뉴를 담았는지 본다.
  final wantedIds = {for (final line in goal.lines) line.menuItemId};
  final strangers = {
    for (final c in order.cart)
      if (!wantedIds.contains(c.item.id)) c.item.name,
  };
  if (strangers.isNotEmpty) {
    reasons.add('미션에 없는 메뉴가 들어 있어요. (${strangers.join(', ')})');
  } else if (order.totalCount > wanted) {
    // 메뉴는 맞는데 옵션이 다른 것을 더 담은 경우.
    reasons.add('미션보다 더 많이 담았어요.');
  }
  final limit = mission.timeLimitSec;
  if (limit != null && elapsedSec > limit) {
    reasons.add('제한 시간 ${limit ~/ 60}분을 넘겼어요.');
  }
  return MissionGrade(reasons: reasons, elapsedSec: elapsedSec);
}

/// 미션을 어떻게 하는지. 통계에서 말로 할 때와 버튼으로 할 때를 비교한다.
enum InputMode {
  voice('VOICE', '말로 하기', '마이크를 누르고 말해요', Icons.mic),
  touch('TOUCH', '버튼으로 하기', '화면을 눌러서 골라요', Icons.touch_app);

  const InputMode(this.code, this.label, this.hint, this.icon);

  /// 서버에 보내는 값.
  final String code;
  final String label;
  final String hint;
  final IconData icon;
}

/// 지금 진행 중인 미션. 화면 공통 틀(KioskScaffold)이 이 값을 보고 미션 배너를 띄웁니다.
final ValueNotifier<Mission?> currentMission = ValueNotifier<Mission?>(null);

/// 지금 미션을 하는 방식. 미션 중이 아니거나 고르지 않았으면 null.
InputMode? currentInputMode;

DateTime? _missionStartedAt;

/// 미션을 시작한다. 이때부터 시간을 잰다.
void startMission(Mission mission, {InputMode? inputMode}) {
  _missionStartedAt = DateTime.now();
  currentInputMode = inputMode;
  missionTracker.start();
  currentMission.value = mission;
}

/// 미션을 끝낸다(완료했거나 도중에 나감).
void endMission() {
  currentMission.value = null;
  currentInputMode = null;
  _missionStartedAt = null;
  missionTracker.stop();
}

/// 미션을 시작한 뒤 지난 시간(초). 진행 중인 미션이 없으면 0.
int get missionElapsedSec {
  final started = _missionStartedAt;
  return started == null ? 0 : DateTime.now().difference(started).inSeconds;
}