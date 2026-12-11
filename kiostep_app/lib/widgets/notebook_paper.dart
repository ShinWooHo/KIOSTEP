import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// 새 미션이 준비되면 제본된 노트의 오른쪽 가장자리부터 한 장을 넘긴다.
class NotebookPaper extends StatefulWidget {
  const NotebookPaper({
    super.key,
    required this.pageId,
    required this.child,
    this.color = paper,
  });

  final Color color;

  final String? pageId;
  final Widget child;

  static const paper = AppTheme.background;
  static const ink = AppTheme.heading;
  static const mutedInk = AppTheme.body;
  static const pen = AppTheme.practiceGreen;
  static const rule = AppTheme.rule;
  static const desk = AppTheme.background;

  @override
  State<NotebookPaper> createState() => _NotebookPaperState();
}

class _NotebookPaperState extends State<NotebookPaper>
    with SingleTickerProviderStateMixin {
  late final _turn =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 520),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _previous = null);
        }
      });
  Widget? _previous;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_previous != null && MediaQuery.disableAnimationsOf(context)) {
      _turn.stop();
      _previous = null;
    }
  }

  @override
  void didUpdateWidget(NotebookPaper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageId != null &&
        oldWidget.pageId != widget.pageId &&
        !MediaQuery.disableAnimationsOf(context)) {
      _previous = oldWidget.child;
      _turn.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previous = _previous;
    final current = _RuledSheet(color: widget.color, child: widget.child);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF626A80),
        borderRadius: BorderRadius.circular(7),
        boxShadow: const [
          BoxShadow(
            color: Color(0x23716B60),
            blurRadius: 7,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 3, right: 2, bottom: 4),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: IgnorePointer(
            ignoring: previous != null,
            child: ExcludeFocus(
              excluding: previous != null,
              child: MediaQuery.disableAnimationsOf(context)
                  ? current
                  : AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      alignment: Alignment.topLeft,
                      child: Stack(
                        alignment: Alignment.topLeft,
                        children: [
                          current,
                          if (previous != null)
                            ExcludeSemantics(
                              child: AnimatedBuilder(
                                animation: _turn,
                                child: TickerMode(
                                  enabled: false,
                                  child: RepaintBoundary(
                                    child: _RuledSheet(
                                      color: widget.color,
                                      child: previous,
                                    ),
                                  ),
                                ),
                                builder: (context, sheet) {
                                  final fold = _PageFold(
                                    Curves.easeInOutCubic.transform(
                                      _turn.value,
                                    ),
                                  );
                                  return CustomPaint(
                                    foregroundPainter: fold,
                                    child: ClipPath(
                                      clipper: _TurnClipper(fold),
                                      child: sheet,
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RuledSheet extends StatelessWidget {
  const _RuledSheet({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PaperPainter(color),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(35, 22, 16, 20),
      child: child,
    ),
  );
}

/// 위·아래 끝이 다른 속도로 지나가면서 일어나는 종이의 접힌 면과 그림자.
class _PageFold extends CustomPainter {
  const _PageFold(this.progress);
  final double progress;

  double tilt(Size size) =>
      math.min(52.0, size.width * .16) * math.sin(math.pi * progress);
  double middle(Size size) => size.width * (1 - progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final x = middle(size);
    final slant = tilt(size);
    final width = slant * .85;
    final top = Offset(x + slant, 0);
    final bottom = Offset(x - slant, size.height);
    final fold = Path()
      ..moveTo(top.dx - width, 0)
      ..lineTo(top.dx, 0)
      ..lineTo(bottom.dx, size.height)
      ..lineTo(bottom.dx - width, size.height)
      ..close();
    final shade = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x37786E60), Color(0xFFFFFDF5), Color(0xFFE4DDCD)],
        stops: [0, .45, 1],
      ).createShader(Rect.fromLTRB(x - width, 0, x, size.height));
    // 기울어진 접힘선을 따라 음영도 같은 각도로 흐르게 한다.
    canvas.save();
    canvas.clipPath(fold);
    canvas.transform(
      (Matrix4.identity()
            ..setEntry(0, 1, -2 * slant / size.height)
            ..setEntry(0, 3, slant))
          .storage,
    );
    canvas.drawRect(Rect.fromLTWH(x - width, 0, width, size.height), shade);
    canvas.restore();
    canvas.drawLine(
      top,
      bottom,
      Paint()
        ..color = const Color(0x657F7569)
        ..strokeWidth = 2.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  @override
  bool shouldRepaint(_PageFold oldDelegate) => progress != oldDelegate.progress;
}

class _TurnClipper extends CustomClipper<Path> {
  const _TurnClipper(this.fold);
  final _PageFold fold;
  @override
  Path getClip(Size size) {
    final x = fold.middle(size);
    final t = fold.tilt(size);
    return Path()
      ..moveTo(0, 0)
      ..lineTo(x + t, 0)
      ..lineTo(x - t, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_TurnClipper oldClipper) =>
      fold.progress != oldClipper.fold.progress;
}

/// 노트에서 뜯어낸 메뉴 메모. 같은 종이에 속하는 조작은 한 묶음으로 둔다.
class TornMenuPaper extends StatelessWidget {
  const TornMenuPaper({super.key, required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _TornEdgePainter(color),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
      child: child,
    ),
  );
}

class _TornEdgePainter extends CustomPainter {
  const _TornEdgePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const edge = Offset(2, 5);
    final path = Path()..moveTo(edge.dx, edge.dy);
    const depths = [1.6, 4.2, 2.8, 6.0, 1.0, 3.8, 2.3];
    for (int i = 1; i * 5 < size.width - 2; i++) {
      path.lineTo(i * 5, depths[i % depths.length]);
    }
    path
      ..lineTo(size.width - 1, 3)
      ..lineTo(size.width - 3, size.height - 2)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawShadow(path, const Color(0x55594F47), 2, true);
    canvas.drawPath(path, Paint()..color = color);
    // 잘린 종이를 붙인 반투명 종이테이프.
    canvas.save();
    canvas.translate(size.width - 48, 4);
    canvas.rotate(.07);
    canvas.drawRect(
      const Rect.fromLTWH(-21, -5, 42, 10),
      Paint()..color = const Color(0xA1DCCFAF),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TornEdgePainter oldDelegate) =>
      color != oldDelegate.color;
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(color, BlendMode.srcOver);
    final paint = Paint()..color = const Color(0xFFE2E6E4);
    for (double y = 38; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    paint.color = const Color(0xFFE9C2BE);
    canvas.drawLine(const Offset(27, 0), Offset(27, size.height), paint);

    // 책등 안쪽의 음영, 펀칭 자국과 납작한 금속 링.
    final gutter = Rect.fromLTWH(0, 0, 17, size.height);
    paint.shader = const LinearGradient(
      colors: [Color(0x30655953), Color(0x00655953)],
    ).createShader(gutter);
    canvas.drawRect(gutter, paint);
    paint.shader = null;
    for (double y = 58; y < size.height; y += 94) {
      paint.color = const Color(0xFFCDC9BC);
      canvas.drawCircle(Offset(10, y + 1), 5, paint);
      paint.color = const Color(0xFF756F68);
      canvas.drawCircle(Offset(10, y), 3.9, paint);
      final loop = Path()
        ..moveTo(-3, y - 4)
        ..quadraticBezierTo(4, y - 7, 10, y);
      paint
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.6
        ..color = const Color(0xFF807D80);
      canvas.drawPath(loop, paint);
      paint
        ..strokeWidth = 1.2
        ..color = const Color(0xFFE4E0D9);
      canvas.drawPath(loop.shift(const Offset(0, -0.8)), paint);
      paint.style = PaintingStyle.fill;
    }
    final x = size.width - 37;
    final ribbon = Path()
      ..moveTo(x, 0)
      ..relativeLineTo(14, 0)
      ..relativeLineTo(0, 22)
      ..relativeLineTo(-7, -5)
      ..relativeLineTo(-7, 5)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = AppTheme.missionBrown);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) => oldDelegate.color != color;
}
