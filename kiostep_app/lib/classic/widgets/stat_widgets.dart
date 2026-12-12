import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/core/tap_voice.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/data/mission_stats.dart';

import 'kiosk_scaffold.dart';
import 'notebook_theme.dart';
import 'notebook_paper.dart';

/// 통계 그래프에서 결과와 비교 값을 구분하는 색.
const Color statGreen = Color(0xFF1E6B45);
const Color statOrange = Color(0xFFA65800);
const Color statMuted = NotebookPaper.mutedInk;
const Color statTrack = Color(0xFFE4E7EC);

/// 막대·선에서 '이전·보조' 값을 나타내는 옅은 세이지.
const Color statSoft = Color(0xFF9DB59F);

/// 걸린 시간 글자. 예) "1분 27초", "2분", "45초"
String tookText(int sec) {
  if (sec < 60) return '$sec초';
  final rest = sec % 60;
  return rest == 0 ? '${sec ~/ 60}분' : '${sec ~/ 60}분 $rest초';
}

/// 원문을 그대로 낭독하면서 짧은 어절과 분·초 단위의 숫자를 한 덩어리로 배치한다.
class RecordText extends StatelessWidget {
  const RecordText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.semanticsLabel,
  });
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final String? semanticsLabel;

  static final _duration = RegExp(r'(\d+분) (\d+초)');
  static final _word = RegExp(r'[^\s\u00a0]+');

  @override
  Widget build(BuildContext context) {
    final grouped = text.replaceAllMapped(
      _duration,
      (m) => '${m[1]}\u00a0${m[2]}',
    );
    final display = grouped.replaceAllMapped(_word, (m) {
      final word = m[0]!.characters;
      return word.length <= 7 ? word.join('\u2060') : m[0]!;
    });
    return Text.rich(
      TextSpan(text: display, semanticsLabel: semanticsLabel ?? text),
      style: style,
      textAlign: textAlign,
    );
  }
}

/// 한 업종에서 성공한 미션의 걸린 시간(오래된 것부터).
class SuccessTimes {
  const SuccessTimes(this.label, this.successes);

  /// 업종 이름. 업종을 나누지 않았으면 null.
  final String? label;
  final List<MissionAttempt> successes;

  List<(String, int)> get measurements => switch (successes.length) {
    0 => [],
    1 => [('성공 시간', successes.single.elapsedSec)],
    _ => [
      ('첫 성공', successes.first.elapsedSec),
      ('최근 성공', successes.last.elapsedSec),
    ],
  };

  String get assessment {
    if (successes.isEmpty) return '미션을 완료하면 걸린 시간을 비교할 수 있어요.';
    if (successes.length == 1) return '한 번 더 성공하면 시간 변화를 확인할 수 있어요.';
    final delta = successes.last.elapsedSec - successes.first.elapsedSec;
    if (delta == 0) return '같은 시간이 걸렸어요.';
    return '이전보다 ${tookText(delta.abs())} ${delta < 0 ? "짧게" : "더"} 걸렸어요.';
  }

  String get spoken => [
    ?label,
    for (final (name, sec) in measurements) '$name ${tookText(sec)}',
    assessment,
  ].join('. ');
}

/// 서버가 보낸 시간순을 보존한다. 최근 열 건을 먼저 고른 다음 성공 여부를 본다.
/// 업종이 다르면 걸리는 시간이 달라서, 성공한 미션이 여러 업종에 걸쳐 있으면
/// 업종별로 나눠 같은 업종끼리만 견준다.
class RecentMissionTimes {
  RecentMissionTimes(List<MissionAttempt> recent)
    : attempts = recent.sublist(math.max(0, recent.length - 10));
  final List<MissionAttempt> attempts;
  late final List<MissionAttempt> successes = attempts
      .where((a) => a.success)
      .toList();
  static const basis = '최근 도전 중 성공한 미션 기준';
  static const byTypeNote = '업종마다 걸리는 시간이 달라서 같은 업종끼리 비교했어요.';

  /// 성공한 미션을 업종별로 나눈 것(최근에 성공한 업종부터).
  late final List<SuccessTimes> byType = () {
    final map = <BusinessType?, List<MissionAttempt>>{};
    for (final a in successes) {
      map.putIfAbsent(a.type, () => []).add(a);
    }
    int lastAt(MapEntry<BusinessType?, List<MissionAttempt>> e) =>
        successes.lastIndexOf(e.value.last);
    final entries = map.entries.toList()
      ..sort((a, b) => lastAt(b).compareTo(lastAt(a)));
    return [
      for (final e in entries) SuccessTimes(e.key?.label ?? '기타', e.value),
    ];
  }();

  /// 성공한 미션이 두 업종 넘게 섞여 있으면 업종별로 보여 준다.
  bool get mixed => byType.length > 1;

  late final SuccessTimes _all = SuccessTimes(null, successes);

  /// 업종이 섞여 있으면 비어 있다([byType]을 본다).
  List<(String, int)> get measurements => mixed ? const [] : _all.measurements;

  String get assessment => mixed ? byTypeNote : _all.assessment;

  String get spoken => [
    basis,
    if (mixed) ...[
      byTypeNote,
      for (final g in byType) g.spoken,
    ] else
      _all.spoken,
  ].join('. ');
}

class SuccessTimeSection extends StatelessWidget {
  const SuccessTimeSection(this.times, {super.key, this.showBars = true});
  final RecentMissionTimes times;
  final bool showBars;

  Widget _measurements(List<(String, int)> entries) {
    final longest = entries.fold(0, (max, item) => math.max(max, item.$2));
    if (showBars && entries.length == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, entry) in entries.indexed)
            StatBar(
              label: entry.$1,
              value: tookText(entry.$2),
              fraction: longest == 0 ? 0 : entry.$2 / longest,
              color: i == 0 ? statSoft : statGreen,
              strong: i == 1,
              labelWidth: 88,
            ),
        ],
      );
    }
    return Wrap(
      spacing: 18,
      runSpacing: 4,
      children: [
        for (final (label, sec) in entries)
          RecordText(
            '$label ${tookText(sec)}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
      ],
    );
  }

  Widget _assessment(String text, {required bool strong}) => RecordText(
    text,
    style: TextStyle(
      fontSize: 18,
      fontWeight: strong ? FontWeight.w700 : FontWeight.normal,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final entries = times.measurements;
    return StatSection(
      title: '걸린 시간',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RecordText(
            RecentMissionTimes.basis,
            style: TextStyle(fontSize: 16, color: statMuted),
          ),
          if (times.mixed) ...[
            const RecordText(
              RecentMissionTimes.byTypeNote,
              style: TextStyle(fontSize: 16, color: statMuted),
            ),
            for (final g in times.byType) ...[
              const SizedBox(height: 14),
              RecordText(
                g.label!,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              _measurements(g.measurements),
              const SizedBox(height: 6),
              _assessment(g.assessment, strong: g.measurements.length == 2),
            ],
          ] else ...[
            if (entries.isNotEmpty) const SizedBox(height: 6),
            _measurements(entries),
            const SizedBox(height: 8),
            _assessment(times.assessment, strong: entries.length == 2),
          ],
        ],
      ),
    );
  }
}

/// 두 입력 방식에 기록이 있을 때만 평균과 성공률을 해석한다.
String inputComparison(InputStat voice, InputStat touch) {
  if (voice.success == 0 && touch.success == 0) return '두 방식 모두 아직 성공 기록이 없어요';
  if (voice.successRate != touch.successRate) {
    return '${voice.successRate > touch.successRate ? "말로" : "버튼으로"} 할 때 성공률이 높아요';
  }
  if (voice.avgSec == touch.avgSec) return '두 방식의 성공률과 평균 시간이 같아요';
  return '성공률은 같고 ${voice.avgSec < touch.avgSec ? "말로" : "버튼으로"} 할 때 평균 시간이 짧아요';
}

/// 미션 기록 세 화면에서만 사용하는 본문과 공통 헤더.
class RecordPage extends StatelessWidget {
  const RecordPage({
    super.key,
    required this.title,
    required this.guide,
    required this.body,
    this.bottom,
  });
  final String title;
  final String guide;
  final Widget body;

  /// 화면 맨 아래에 붙는 큰 버튼(없어도 된다).
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => NotebookTheme(
    child: KioskScaffold(
      title:
          title == '내 미션 기록' &&
              MediaQuery.sizeOf(context).width <
                  MediaQuery.textScalerOf(context).scale(245)
          ? '내 미션\n기록'
          : title,
      guide: guide,
      wrapTitle: true,
      showGuide: false,
      bottom: bottom,
      body: ColoredBox(
        color: NotebookPaper.paper,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SizedBox.expand(child: body),
          ),
        ),
      ),
    ),
  );
}

class RecordFilter extends StatelessWidget {
  const RecordFilter({
    super.key,
    required this.value,
    required this.onChanged,
    this.includeAll = false,
  });
  final BusinessType? value;
  final bool includeAll;
  final ValueChanged<BusinessType?> onChanged;

  @override
  Widget build(BuildContext context) {
    final choices = <BusinessType?>[
      if (includeAll) null,
      ...BusinessType.values,
    ];
    String label(BusinessType? t) => t?.label ?? '전체 업종';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFDAB99D)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value?.name ?? 'all',
            itemHeight: null,
            menuWidth: math.min(210, MediaQuery.sizeOf(context).width - 40),
            iconSize: 21,
            selectedItemBuilder: (_) => [
              for (final type in choices)
                if (type == value)
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: RecordText(label(type)),
                    ),
                  )
                else
                  const SizedBox.shrink(),
            ],
            dropdownColor: NotebookPaper.paper,
            borderRadius: BorderRadius.circular(12),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: NotebookPaper.ink,
            ),
            items: [
              for (final type in choices)
                DropdownMenuItem(
                  value: type?.name ?? 'all',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: RecordText(label(type)),
                    ),
                  ),
                ),
            ],
            onChanged: (name) {
              if (name == null) return;
              final type = name == 'all'
                  ? null
                  : BusinessType.values.byName(name);
              sayChoice(context, label(type));
              onChanged(type);
            },
          ),
        ),
      ),
    );
  }
}

/// 제목이 있는 정보 단락. 강조 배경을 지정한 경우에만 안쪽 여백을 더한다.
class StatSection extends StatelessWidget {
  const StatSection({
    super.key,
    this.title,
    this.note,
    required this.child,
    this.color,
  });

  final String? title;
  final String? note;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final note = this.note;
    return Container(
      padding: color == null ? EdgeInsets.zero : const EdgeInsets.all(16),
      decoration: color == null
          ? null
          : BoxDecoration(
              color: color,
              // 연습 방식 카드처럼 바탕보다 조금 진한 얇은 테두리를 두른다.
              border: Border.all(
                color: Color.alphaBlend(
                  Colors.black.withValues(alpha: .10),
                  color!,
                ),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                RecordText(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: NotebookPaper.ink,
                  ),
                ),
                if (note != null)
                  RecordText(
                    note,
                    style: const TextStyle(fontSize: 16, color: statMuted),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}

/// 가로 막대 한 줄: [label] | 막대 | [value].
/// [fraction]은 막대 길이(0~1). [strong]이면 글자에도 [color]를 입힌다.
class StatBar extends StatelessWidget {
  const StatBar({
    super.key,
    required this.label,
    required this.fraction,
    required this.value,
    required this.color,
    this.strong = false,
    this.labelWidth = 52,
    this.valueWidth = 96,
  });

  final String label;
  final double fraction;
  final String value;
  final Color color;
  final bool strong;
  final double labelWidth;
  final double valueWidth;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: strong ? color : NotebookPaper.ink,
    );
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 190),
        curve: Curves.easeOut,
        builder: (_, value, _) => ColoredBox(
          color: statTrack,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value,
              child: SizedBox(height: 9, child: ColoredBox(color: color)),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context);
          final left = scale.scale(labelWidth);
          final right = scale.scale(valueWidth);
          if (box.maxWidth < left + right + 120) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    RecordText(label, style: textStyle),
                    RecordText(value, style: textStyle),
                  ],
                ),
                const SizedBox(height: 5),
                bar,
              ],
            );
          }
          return Row(
            children: [
              SizedBox(
                width: left,
                child: RecordText(label, style: textStyle),
              ),
              const SizedBox(width: 8),
              Expanded(child: bar),
              const SizedBox(width: 8),
              SizedBox(
                width: right,
                child: RecordText(
                  value,
                  textAlign: TextAlign.right,
                  style: textStyle,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 세로축은 0초부터 시작하고, 가로축은 서버가 보낸 도전 순서를 따른다.
class TimeLineChart extends StatelessWidget {
  const TimeLineChart({super.key, required this.attempts});
  final List<MissionAttempt> attempts;

  @override
  Widget build(BuildContext context) {
    if (attempts.isEmpty) return const SizedBox.shrink();
    final most = attempts.map((a) => a.elapsedSec).reduce(math.max);
    final step = most <= 60
        ? 15
        : most <= 180
        ? 30
        : 60;
    final top = math.max(step * 2, (most / (step * 2)).ceil() * step * 2);
    final description = [
      for (final (i, a) in attempts.indexed)
        '${i + 1}번째, ${a.success ? "성공" : "실패"}, ${tookText(a.elapsedSec)}',
    ].join('. ');
    const axis = TextStyle(fontSize: 15, color: statMuted);
    final scaler = MediaQuery.textScalerOf(context);
    final halfLabel = scaler.scale(15) * .8;
    return Semantics(
      label: description,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            children: [
              if (attempts.length == 1)
                RecordText(
                  '이번 도전 ${tookText(attempts.single.elapsedSec)}',
                  style: axis,
                )
              else ...[
                RecordText(
                  '처음 ${tookText(attempts.first.elapsedSec)}',
                  style: axis,
                ),
                RecordText(
                  '최근 ${tookText(attempts.last.elapsedSec)}',
                  style: axis,
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 150 + 2 * halfLabel,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final n in [top, top ~/ 2, 0])
                      RecordText('$n초', style: axis),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: halfLabel),
                      child: SizedBox(
                        width: double.infinity,
                        height: 150,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 190),
                          builder: (_, progress, _) => CustomPaint(
                            painter: _TimePlot(attempts, top, progress),
                          ),
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (_, box) {
                        final allFit =
                            box.maxWidth >= attempts.length * scaler.scale(19);
                        return Row(
                          mainAxisAlignment: attempts.length == 1
                              ? MainAxisAlignment.center
                              : MainAxisAlignment.spaceBetween,
                          children: [
                            for (final (i, _) in attempts.indexed)
                              if (allFit || i == 0 || i == attempts.length - 1)
                                RecordText(
                                  allFit ? '${i + 1}' : '${i + 1}회',
                                  style: axis,
                                ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimePlot extends CustomPainter {
  const _TimePlot(this.attempts, this.top, this.progress);
  final List<MissionAttempt> attempts;
  final int top;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 6.0;
    final span = math.max(0.0, size.width - 2 * inset);
    final rule = Paint()
      ..color = statTrack
      ..strokeWidth = 1;
    for (final y in [0.0, size.height / 2, size.height]) {
      canvas.drawLine(Offset(inset, y), Offset(size.width - inset, y), rule);
    }
    final points = [
      for (final (i, a) in attempts.indexed)
        Offset(
          attempts.length == 1
              ? size.width / 2
              : inset + span * i / (attempts.length - 1),
          size.height * (1 - a.elapsedSec / top),
        ),
    ];
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(0, -inset, size.width * progress, size.height + inset),
    );
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = statSoft
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    for (final (i, p) in points.indexed) {
      canvas.drawCircle(
        p,
        5,
        Paint()..color = attempts[i].success ? statGreen : NotebookPaper.paper,
      );
      canvas.drawCircle(
        p,
        5,
        Paint()
          ..color = attempts[i].success ? statGreen : statOrange
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TimePlot old) =>
      old.attempts != attempts || old.top != top || old.progress != progress;
}
