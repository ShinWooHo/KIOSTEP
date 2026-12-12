import 'mission_models.dart';
import 'mission_repository.dart';

/// 보고서의 한 곳: 어느 업종의 어느 단계인지와 그곳의 실수·시간.
class ReportSpot {
  const ReportSpot({
    required this.place,
    required this.step,
    required this.tries,
    required this.mistakes,
    required this.avgSec,
  });

  /// 업종 이름(카페, 기차…). 모르는 업종이면 '기타'.
  final String place;

  /// 단계 이름(메뉴, 도착역…).
  final String step;

  /// 이 단계를 지난 횟수.
  final int tries;

  /// 실수 합계.
  final int mistakes;

  /// 평균 머문 시간(초).
  final double avgSec;

  String get label => '$place · $step';
}

/// 한 방식(말로 / 버튼으로)으로 한 미션의 합계.
class ReportMode {
  const ReportMode({
    required this.mode,
    required this.total,
    required this.success,
    required this.avgSec,
    required this.mistakes,
  });

  final InputMode mode;
  final int total;
  final int success;
  final int avgSec;
  final int mistakes;

  int get successRate => total == 0 ? 0 : (success * 100 / total).round();
}

/// 하루 동안 한 미션.
class ReportDay {
  ReportDay(this.date, this.records);

  /// 그날(시각은 0시).
  final DateTime date;

  /// 그날 한 미션(이른 것부터).
  final List<MissionRecord> records;

  int get total => records.length;
  int get success => records.where((r) => r.success).length;
  int get fail => total - success;
  int get avgSec =>
      (records.fold(0, (s, r) => s + r.elapsedSec) / total).round();
  int get mistakes =>
      records.fold(0, (s, r) => s + MissionReport.mistakesOf(r));

  /// 예) "12월 7일 (월)"
  String get label =>
      '${date.month}월 ${date.day}일 (${'월화수목금토일'[date.weekday - 1]})';

  /// 그날 가장 힘들었던 곳. 실수가 가장 많은 단계이고, 실수가 없었으면 가장 오래 머문 단계다.
  /// 단계 기록이 없는 날은 null.
  ReportSpot? get hardest => MissionReport.spotsOf(records).firstOrNull;
}

/// 한 업종(카페, 기차…)에서 한 미션의 합계.
class ReportPlace {
  const ReportPlace({
    required this.place,
    required this.total,
    required this.success,
    required this.avgSec,
    required this.mistakes,
  });

  final String place;
  final int total;
  final int success;
  final int avgSec;
  final int mistakes;

  int get successRate => total == 0 ? 0 : (success * 100 / total).round();
}

/// 걸린 시간 변화에서 한 업종의 미션 묶음.
class ReportTimeGroup {
  const ReportTimeGroup(this.place, this.records);

  /// 업종 이름(카페, 기차…). 모르는 업종이면 '기타'.
  final String place;

  /// 그 업종의 미션(오래된 것부터).
  final List<MissionRecord> records;

  int get total => records.length;
  int get success => records.where((r) => r.success).length;

  /// 성공한 미션이 두 번 넘어야 처음과 최근을 견줄 수 있다.
  bool get canCompare => success >= 2;

  /// 그 업종에서 성공한 미션끼리 견준 한 줄.
  /// 실패한 미션은 끝까지 하지 않아 시간이 짧을 수 있어서 견주지 않는다.
  String get change {
    final ok = records.where((r) => r.success).toList();
    if (ok.isEmpty) return '성공하면 걸린 시간을 견줄 수 있어요';
    if (ok.length == 1) return '한 번 더 성공하면 시간 변화를 볼 수 있어요';
    const took = MissionReport.took;
    final first = ok.first.elapsedSec;
    final last = ok.last.elapsedSec;
    final diff = first > last
        ? '${took(first - last)} 빨라졌어요'
        : first < last
        ? '${took(last - first)} 더 걸렸어요'
        : '걸린 시간이 같아요';
    return '처음 ${took(first)} → 최근 ${took(last)} · $diff';
  }
}

/// 카카오톡으로 보내는 미션 통계 보고서의 내용.
///
/// 서버가 준 미션 기록([MissionRecord])만으로 계산한다. 그래서 요약 쪽의 숫자와
/// 미션별 기록 쪽의 숫자가 늘 맞는다.
class MissionReport {
  MissionReport._({
    required this.name,
    required this.records,
    required this.spots,
    required this.mistakeSpots,
    required this.slowSteps,
    required this.modes,
  });

  /// 미션별 기록 쪽에 보여 주는 최대 개수.
  static const maxCards = 4;

  /// 걸린 시간 변화에 보여 주는 최대 개수.
  static const maxTrend = 8;

  /// [records]는 순서와 상관없이 받는다(안에서 시간순으로 놓는다).
  factory MissionReport.from(
    List<MissionRecord> records, {
    required String name,
  }) {
    final sorted = [...records]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final spots = spotsOf(sorted);
    final mistakeSpots = spots.where((s) => s.mistakes > 0).toList();
    final slowSteps = spots.where((s) => s.avgSec >= 0.5).toList()
      ..sort((a, b) => b.avgSec.compareTo(a.avgSec));

    final modes = [
      for (final mode in InputMode.values)
        () {
          final mine = sorted.where((r) => r.inputMode == mode).toList();
          return ReportMode(
            mode: mode,
            total: mine.length,
            success: mine.where((r) => r.success).length,
            avgSec: mine.isEmpty
                ? 0
                : (mine.fold(0, (s, r) => s + r.elapsedSec) / mine.length)
                      .round(),
            mistakes: mine.fold(0, (s, r) => s + mistakesOf(r)),
          );
        }(),
    ];

    return MissionReport._(
      name: name,
      records: sorted,
      spots: spots,
      mistakeSpots: mistakeSpots.take(4).toList(),
      slowSteps: slowSteps.take(3).toList(),
      modes: modes,
    );
  }

  /// 회원 이름.
  final String name;

  /// 미션 기록(오래된 것부터).
  final List<MissionRecord> records;

  /// 업종·단계별 기록 모두(실수가 많은 것부터, 같으면 오래 걸린 것부터).
  final List<ReportSpot> spots;

  /// 실수가 많았던 곳(많은 것부터, 최대 4곳).
  final List<ReportSpot> mistakeSpots;

  /// 오래 걸린 단계(평균이 긴 것부터, 최대 3곳).
  final List<ReportSpot> slowSteps;

  /// 말로 하기 / 버튼으로 하기.
  final List<ReportMode> modes;

  /// 미션 한 건의 실수 합계.
  static int mistakesOf(MissionRecord r) =>
      r.steps.fold(0, (s, step) => s + step.mistakes);

  /// [records]의 단계 기록을 업종·단계별로 모은다(실수가 많은 것부터, 같으면 오래 걸린 것부터).
  static List<ReportSpot> spotsOf(Iterable<MissionRecord> records) {
    final tries = <(String, String), int>{};
    final mistakes = <(String, String), int>{};
    final millis = <(String, String), int>{};
    for (final r in records) {
      final place = r.type?.label ?? '기타';
      for (final s in r.steps) {
        final key = (place, s.name);
        tries[key] = (tries[key] ?? 0) + 1;
        mistakes[key] = (mistakes[key] ?? 0) + s.mistakes;
        millis[key] = (millis[key] ?? 0) + s.durationMs;
      }
    }
    return [
      for (final key in tries.keys)
        ReportSpot(
          place: key.$1,
          step: key.$2,
          tries: tries[key]!,
          mistakes: mistakes[key]!,
          avgSec: millis[key]! / tries[key]! / 1000,
        ),
    ]..sort((a, b) {
      final byMistakes = b.mistakes.compareTo(a.mistakes);
      return byMistakes != 0 ? byMistakes : b.avgSec.compareTo(a.avgSec);
    });
  }

  /// 날짜별 기록(최근 날부터).
  List<ReportDay> get days {
    final byDay = <DateTime, List<MissionRecord>>{};
    for (final r in records) {
      final t = r.createdAt;
      byDay.putIfAbsent(DateTime(t.year, t.month, t.day), () => []).add(r);
    }
    final dates = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final d in dates) ReportDay(d, byDay[d]!)];
  }

  /// 업종별 합계(미션을 많이 한 업종부터).
  List<ReportPlace> get places {
    final byPlace = <String, List<MissionRecord>>{};
    for (final r in records) {
      byPlace.putIfAbsent(r.type?.label ?? '기타', () => []).add(r);
    }
    return [
      for (final e in byPlace.entries)
        ReportPlace(
          place: e.key,
          total: e.value.length,
          success: e.value.where((r) => r.success).length,
          avgSec: (e.value.fold(0, (s, r) => s + r.elapsedSec) / e.value.length)
              .round(),
          mistakes: e.value.fold(0, (s, r) => s + mistakesOf(r)),
        ),
    ]..sort((a, b) => b.total.compareTo(a.total));
  }

  /// 말로 해 본 횟수와 그중 앱이 알아들은 횟수.
  int get voiceTry => records.fold(
    0,
    (s, r) => s + r.steps.fold(0, (t, step) => t + step.voiceTry),
  );
  int get voiceOk => records.fold(
    0,
    (s, r) => s + r.steps.fold(0, (t, step) => t + step.voiceOk),
  );

  int get total => records.length;
  int get success => records.where((r) => r.success).length;
  int get successRate => total == 0 ? 0 : (success * 100 / total).round();
  int get avgSec => total == 0
      ? 0
      : (records.fold(0, (s, r) => s + r.elapsedSec) / total).round();
  int get mistakes => records.fold(0, (s, r) => s + mistakesOf(r));

  ReportMode modeOf(InputMode mode) => modes.firstWhere((m) => m.mode == mode);

  /// 기록한 기간. 예) "12월 1일 ~ 12월 11일", 하루뿐이면 "12월 11일"
  String get period {
    if (records.isEmpty) return '';
    String day(DateTime d) => '${d.month}월 ${d.day}일';
    final from = day(records.first.createdAt);
    final to = day(records.last.createdAt);
    return from == to ? from : '$from ~ $to';
  }

  /// 맨 위 한 줄 요약.
  String get headline {
    final counts = '미션 $total번 중 $success번 성공했어요.';
    if (successRate >= 80) return '$counts 아주 잘하고 있어요!';
    if (successRate >= 50) return '$counts 조금만 더 연습하면 돼요.';
    return '$counts 천천히 다시 해 봐요.';
  }

  /// 걸린 시간 변화에 쓰는 기록(오래된 것부터, 최근 [maxTrend]개).
  List<MissionRecord> get trend => records.length <= maxTrend
      ? records
      : records.sublist(records.length - maxTrend);

  /// 걸린 시간 변화: 최근 [maxTrend]개를 업종별로 묶은 것(최근에 한 업종부터).
  /// 업종이 다르면 걸리는 시간이 달라서 업종끼리만 견준다.
  List<ReportTimeGroup> get timeGroups {
    final byPlace = <String, List<MissionRecord>>{};
    for (final r in trend) {
      byPlace.putIfAbsent(r.type?.label ?? '기타', () => []).add(r);
    }
    return [for (final e in byPlace.entries) ReportTimeGroup(e.key, e.value)]
      ..sort(
        (a, b) => b.records.last.createdAt.compareTo(a.records.last.createdAt),
      );
  }

  /// 견줄 수 있는 업종(성공 두 번 이상)마다 한 줄.
  /// 예) "카페 · 처음 1분 50초 → 최근 1분 · 50초 빨라졌어요"
  List<String> get timeChanges => [
    for (final g in timeGroups)
      if (g.canCompare) '${g.place} · ${g.change}',
  ];

  /// 미션 이름과 매장. 이름이 없는 예전 기록은 "카페 미션"처럼 적는다.
  static String nameOf(MissionRecord r) {
    final title = r.title?.trim() ?? '';
    final place = r.placeName?.trim() ?? '';
    return [
      title.isNotEmpty ? title : '${r.type?.label ?? '기타'} 미션',
      if (place.isNotEmpty) place,
    ].join(' · ');
  }

  /// 실수한 단계 이름(단계 순서대로).
  static List<String> mistakeStepsOf(MissionRecord r) => [
    for (final s in r.steps)
      if (s.mistakes > 0) s.name,
  ];

  /// 미션별 기록 쪽에 보여 주는 기록(최근 것부터, 최대 [maxCards]개).
  List<MissionRecord> get latest => records.reversed.take(maxCards).toList();

  /// [latest]에 들지 못한 미션 수.
  int get moreCount => total > maxCards ? total - maxCards : 0;

  /// 다음 연습 추천(최대 3줄).
  List<String> get tips {
    final tips = <String>[];
    if (mistakeSpots.isNotEmpty) {
      final s = mistakeSpots.first;
      tips.add("${s.place}의 '${s.step}' 단계에서 실수가 가장 많았어요. 천천히 다시 연습해 보세요.");
    } else if (slowSteps.isNotEmpty) {
      final s = slowSteps.first;
      tips.add("${s.place}의 '${s.step}' 단계가 가장 오래 걸려요. 한 번 더 해 보면 빨라져요.");
    }
    final failed = records.reversed.where((r) => !r.success).firstOrNull;
    if (failed != null) {
      final title = failed.title ?? failed.type?.label;
      tips.add(
        title == null ? '실패한 미션에 다시 도전해 보세요.' : "실패한 '$title' 미션에 다시 도전해 보세요.",
      );
    }
    final voice = modeOf(InputMode.voice), touch = modeOf(InputMode.touch);
    if (voice.total == 0 && touch.total > 0) {
      tips.add('말로 하기로도 도전해 보세요. 마이크를 누르고 말하면 돼요.');
    } else if (touch.total == 0 && voice.total > 0) {
      tips.add('버튼으로 하기로도 도전해 보세요. 화면을 눌러서 고르면 돼요.');
    } else if (voice.total > 0 && touch.total > 0) {
      final better = voice.successRate != touch.successRate
          ? (voice.successRate > touch.successRate ? voice : touch)
          : (voice.avgSec == touch.avgSec
                ? null
                : (voice.avgSec < touch.avgSec ? voice : touch));
      if (better != null) {
        tips.add(
          better.mode == InputMode.voice
              ? '말로 할 때 더 잘하세요. 어려운 미션은 말로 해 보세요.'
              : '버튼으로 할 때 더 잘하세요. 어려운 미션은 버튼으로 해 보세요.',
        );
      }
    }
    if (tips.isEmpty) tips.add('잘하고 있어요! 다른 업종의 미션에도 도전해 보세요.');
    return tips.take(3).toList();
  }

  /// 보고서 파일과 함께 보내는 한 줄 글.
  String get shareText =>
      '[키오스텝] $name 님의 키오스크 연습 보고서예요. '
      '미션 $total번 중 $success번 성공(성공률 $successRate%).';

  /// 걸린 시간 글자. 예) "1분 27초", "45초"
  static String took(int sec) {
    if (sec < 60) return '$sec초';
    final rest = sec % 60;
    return rest == 0 ? '${sec ~/ 60}분' : '${sec ~/ 60}분 $rest초';
  }
}
