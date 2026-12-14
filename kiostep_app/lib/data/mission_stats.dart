import 'mission_models.dart';
import 'models.dart';

/// F-MS04 서버가 모아 준 내 미션 통계(GET /api/missions/stats).
class MissionStats {
  const MissionStats({
    required this.total,
    required this.success,
    required this.avgSec,
    required this.recent,
    required this.weekly,
    required this.steps,
    required this.failReasons,
    required this.byInput,
  });

  /// 도전 횟수, 성공 횟수, 평균 걸린 시간(초).
  final int total;
  final int success;
  final int avgSec;

  /// 최근 10번(오래된 것부터).
  final List<MissionAttempt> recent;

  /// 최근 4주(오래된 주부터).
  final List<MissionWeek> weekly;

  /// 단계별 기록(단계 순서대로).
  final List<StepStat> steps;

  /// 자주 나온 실패 이유(많은 것부터).
  final List<ReasonCount> failReasons;

  /// 말로 하기 / 버튼으로 하기.
  final List<InputStat> byInput;

  factory MissionStats.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>;
    List<T> list<T>(String key, T Function(Map<String, dynamic>) read) => [
      for (final e in json[key] as List? ?? const [])
        read(e as Map<String, dynamic>),
    ];
    return MissionStats(
      total: summary['total'] as int,
      success: summary['success'] as int,
      avgSec: summary['avgSec'] as int,
      recent: list('recent', MissionAttempt.fromJson),
      weekly: list('weekly', MissionWeek.fromJson),
      steps: list('steps', StepStat.fromJson),
      failReasons: list('failReasons', ReasonCount.fromJson),
      byInput: list('byInput', InputStat.fromJson),
    );
  }

  /// 성공률(0~100).
  int get successRate => total == 0 ? 0 : (success * 100 / total).round();

  /// 최근 기록 중 처음 걸린 시간과 마지막 걸린 시간. 두 번 넘게 해야 비교한다.
  int? get firstSec => recent.length < 2 ? null : recent.first.elapsedSec;
  int? get latestSec => recent.length < 2 ? null : recent.last.elapsedSec;

  /// 가장 어려운 단계: 실수가 가장 많은 단계(같으면 더 오래 걸린 단계).
  /// 실수가 하나도 없으면 null.
  StepStat? get hardestStep {
    StepStat? best;
    for (final s in steps) {
      if (s.mistakes == 0) continue;
      if (best == null ||
          s.mistakes > best.mistakes ||
          (s.mistakes == best.mistakes && s.avgSec > best.avgSec)) {
        best = s;
      }
    }
    return best;
  }

  /// [mode]로 한 기록. 서버가 늘 둘 다 주지만, 없으면 null.
  InputStat? inputOf(InputMode mode) {
    for (final s in byInput) {
      if (s.mode == mode.code) return s;
    }
    return null;
  }

  /// 더 잘한 방식. 둘 다 해 봤을 때만 고른다.
  /// 성공률이 높은 쪽, 같으면 평균 시간이 짧은 쪽. 완전히 같으면 null.
  InputMode? get betterMode {
    final voice = inputOf(InputMode.voice);
    final touch = inputOf(InputMode.touch);
    if (voice == null || touch == null || voice.total == 0 || touch.total == 0) {
      return null;
    }
    if (voice.successRate != touch.successRate) {
      return voice.successRate > touch.successRate
          ? InputMode.voice
          : InputMode.touch;
    }
    if (voice.avgSec != touch.avgSec) {
      return voice.avgSec < touch.avgSec ? InputMode.voice : InputMode.touch;
    }
    return null;
  }
}

/// 도전 한 번.
class MissionAttempt {
  const MissionAttempt({
    required this.elapsedSec,
    required this.success,
    required this.date,
    this.type,
  });

  final int elapsedSec;
  final bool success;
  final DateTime date;

  /// 업종. 업종을 보내지 않는 예전 서버에서는 null.
  final BusinessType? type;

  factory MissionAttempt.fromJson(Map<String, dynamic> json) => MissionAttempt(
    elapsedSec: json['elapsedSec'] as int,
    success: json['success'] as bool,
    date: DateTime.parse(json['date'] as String),
    type: BusinessType.values
        .where((t) => t.name == json['businessType'])
        .firstOrNull,
  );
}

/// 한 주(그 주 월요일)의 도전 횟수와 성공 횟수.
class MissionWeek {
  const MissionWeek({
    required this.weekStart,
    required this.total,
    required this.success,
  });

  final DateTime weekStart;
  final int total;
  final int success;

  int get successRate => total == 0 ? 0 : (success * 100 / total).round();

  factory MissionWeek.fromJson(Map<String, dynamic> json) => MissionWeek(
    weekStart: DateTime.parse(json['weekStart'] as String),
    total: json['total'] as int,
    success: json['success'] as int,
  );
}

/// 한 단계의 기록 수, 평균 시간(초), 실수 합계.
class StepStat {
  const StepStat({
    required this.name,
    required this.tries,
    required this.avgSec,
    required this.mistakes,
  });

  final String name;
  final int tries;
  final double avgSec;
  final int mistakes;

  factory StepStat.fromJson(Map<String, dynamic> json) => StepStat(
    name: json['name'] as String,
    tries: json['tries'] as int,
    avgSec: (json['avgSec'] as num).toDouble(),
    mistakes: json['mistakes'] as int,
  );
}

/// 실패 이유와 나온 횟수.
class ReasonCount {
  const ReasonCount({required this.reason, required this.count});

  final String reason;
  final int count;

  factory ReasonCount.fromJson(Map<String, dynamic> json) => ReasonCount(
    reason: json['reason'] as String,
    count: json['count'] as int,
  );
}

/// 한 방식(말로 / 버튼으로)의 기록. voiceRetry: 다시 말해야 했던 횟수.
class InputStat {
  const InputStat({
    required this.mode,
    required this.total,
    required this.success,
    required this.avgSec,
    required this.mistakes,
    required this.voiceRetry,
    required this.steps,
  });

  /// VOICE 또는 TOUCH.
  final String mode;
  final int total;
  final int success;
  final int avgSec;
  final int mistakes;
  final int voiceRetry;
  final List<StepStat> steps;

  int get successRate => total == 0 ? 0 : (success * 100 / total).round();

  factory InputStat.fromJson(Map<String, dynamic> json) => InputStat(
    mode: json['mode'] as String,
    total: json['total'] as int,
    success: json['success'] as int,
    avgSec: json['avgSec'] as int,
    mistakes: json['mistakes'] as int,
    voiceRetry: json['voiceRetry'] as int,
    steps: [
      for (final e in json['steps'] as List? ?? const [])
        StepStat.fromJson(e as Map<String, dynamic>),
    ],
  );
}
