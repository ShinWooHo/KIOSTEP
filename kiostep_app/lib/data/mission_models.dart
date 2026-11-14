import 'package:material_ui/material_ui.dart';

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
}

/// 지금 진행 중인 미션. 화면 공통 틀(KioskScaffold)이 이 값을 보고 미션 배너를 띄웁니다.
/// 채점·성공 판정은 아직 없습니다(회의 후 설계).
final ValueNotifier<Mission?> currentMission = ValueNotifier<Mission?>(null);
