import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/mission_stats.dart';
import 'notebook_paper.dart';

/// 통계 화면에서 함께 쓰는 색.
const Color statGreen = Color(0xFF1E6B45);
const Color statRed = Color(0xFF9C2B2B);
const Color statOrange = Color(0xFFA65800);
const Color statMuted = NotebookPaper.mutedInk;
const Color statTrack = Color(0xFFE4E7EC);

/// 걸린 시간 글자. 예) "1분 27초", "2분", "45초"
String tookText(int sec) {
  if (sec < 60) return '$sec초';
  final rest = sec % 60;
  return rest == 0 ? '${sec ~/ 60}분' : '${sec ~/ 60}분 $rest초';
}

/// 흰 바탕 상자. 위에 제목과 오른쪽 작은 설명([note])을 붙일 수 있다.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    this.title,
    this.note,
    required this.child,
    this.color = Colors.white,
  });

  final String? title;
  final String? note;
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final note = this.note;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: NotebookPaper.rule),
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (note != null)
                  Text(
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
      child: LinearProgressIndicator(
        value: fraction.clamp(0.0, 1.0),
        color: color,
        backgroundColor: statTrack,
        minHeight: 12,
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
                    Text(label, style: textStyle),
                    Text(value, style: textStyle),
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
                child: Text(label, style: textStyle),
              ),
              const SizedBox(width: 8),
              Expanded(child: bar),
              const SizedBox(width: 8),
              SizedBox(
                width: right,
                child: Text(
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

/// 걸린 시간 꺾은선 그래프. 성공은 초록 점, 실패는 빨간 테두리 빈 점.
class TimeLineChart extends StatelessWidget {
  const TimeLineChart({super.key, required this.attempts});

  /// 오래된 것부터.
  final List<MissionAttempt> attempts;

  @override
  Widget build(BuildContext context) {
    final fails = [
      for (var i = 0; i < attempts.length; i++)
        if (!attempts[i].success) '${i + 1}번째',
    ];
    final label = StringBuffer(
      '최근 ${attempts.length}번 도전의 걸린 시간이 '
      '${tookText(attempts.first.elapsedSec)}에서 '
      '${tookText(attempts.last.elapsedSec)}로 바뀌었어요.',
    );
    if (fails.isNotEmpty) label.write(' ${fails.join(', ')}는 실패했어요.');
    return Semantics(
      label: label.toString(),
      excludeSemantics: true,
      child: SizedBox(
        height: 210,
        width: double.infinity,
        child: CustomPaint(
          painter: _TimeLinePainter(
            attempts,
            Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _TimeLinePainter extends CustomPainter {
  _TimeLinePainter(this.attempts, this.lineColor);

  final List<MissionAttempt> attempts;
  final Color lineColor;

  static const _left = 52.0;
  static const _right = 14.0;
  static const _top = 26.0;
  static const _bottom = 30.0;

  /// 글자를 (x, y)에 그린다. [align]이 0이면 왼쪽, 0.5면 가운데, 1이면 오른쪽 맞춤.
  void _text(
    Canvas canvas,
    String text,
    double x,
    double y, {
    double align = 0.5,
    double size = 14,
    Color color = statMuted,
    bool bold = false,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, Offset(x - p.width * align, y - p.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (attempts.isEmpty) return;
    final plotW = size.width - _left - _right;
    final plotH = size.height - _top - _bottom;
    final bottomY = _top + plotH;

    // 세로 눈금: 0, 가운데, 맨 위. 맨 위는 15초·30초·1분 단위로 올린다.
    final most = attempts.map((a) => a.elapsedSec).reduce(math.max);
    final step = most <= 60 ? 15 : (most <= 180 ? 30 : 60);

    // 가운데 눈금도 딱 떨어지게, 맨 위를 눈금 두 칸 단위로 올린다(예: 30초 · 1분).
    final top = math.max(step * 2, (most / (step * 2)).ceil() * step * 2);

    double xOf(int i) => attempts.length == 1
        ? _left + plotW / 2
        : _left + plotW * i / (attempts.length - 1);
    double yOf(int sec) => bottomY - plotH * sec / top;

    final grid = Paint()
      ..color = statTrack
      ..strokeWidth = 1;
    for (final v in [top ~/ 2, top]) {
      canvas.drawLine(
        Offset(_left, yOf(v)),
        Offset(size.width - _right, yOf(v)),
        grid,
      );
      _text(canvas, tookText(v), _left - 6, yOf(v), align: 1);
    }
    canvas.drawLine(
      Offset(_left, bottomY),
      Offset(size.width - _right, bottomY),
      Paint()
        ..color = const Color(0xFFB8C0CC)
        ..strokeWidth = 1.5,
    );
    _text(canvas, '0', _left - 6, bottomY, align: 1);

    // 선
    final path = Path();
    for (var i = 0; i < attempts.length; i++) {
      final o = Offset(xOf(i), yOf(attempts[i].elapsedSec));
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // 점과 아래 회차 번호
    for (var i = 0; i < attempts.length; i++) {
      final a = attempts[i];
      final o = Offset(xOf(i), yOf(a.elapsedSec));
      if (a.success) {
        canvas.drawCircle(o, 7.5, Paint()..color = Colors.white);
        canvas.drawCircle(o, 6.5, Paint()..color = statGreen);
      } else {
        canvas.drawCircle(o, 6, Paint()..color = Colors.white);
        canvas.drawCircle(
          o,
          6,
          Paint()
            ..color = statRed
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
      _text(canvas, '${i + 1}', o.dx, bottomY + 16);
    }

    // 처음과 마지막 시간 글자
    final last = attempts.length - 1;
    final lastColor = attempts[last].success ? statGreen : statRed;
    if (last > 0) {
      final firstColor = attempts[0].success ? statGreen : statRed;
      _text(
        canvas,
        tookText(attempts[0].elapsedSec),
        xOf(0),
        yOf(attempts[0].elapsedSec) - 16,
        align: 0,
        size: 15,
        color: firstColor,
        bold: true,
      );
    }
    _text(
      canvas,
      tookText(attempts[last].elapsedSec),
      xOf(last),
      yOf(attempts[last].elapsedSec) - 16,
      align: last == 0 ? 0.5 : 1,
      size: 15,
      color: lastColor,
      bold: true,
    );
  }

  @override
  bool shouldRepaint(_TimeLinePainter old) =>
      old.attempts != attempts || old.lineColor != lineColor;
}
