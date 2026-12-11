import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// 새 미션이 준비되면 제본된 노트의 오른쪽 가장자리부터 한 장을 넘긴다.
class NotebookPaper extends StatefulWidget {
  const NotebookPaper({
    super.key,
    required this.pageId,
    this.loadingNextPage = false,
    this.color = paper,
    required this.child,
  });

  final String? pageId;
  final bool loadingNextPage;
  final Color color;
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
  static const _duration = Duration(milliseconds: 640);
  late final _turn = AnimationController(vsync: this, duration: _duration)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _previous = null);
      }
    });
  Widget? _previous;
  Widget? _beforeLoading;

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
    if (oldWidget.pageId == widget.pageId) {
      if (widget.loadingNextPage && !oldWidget.loadingNextPage) {
        _beforeLoading = oldWidget.child;
      } else if (!widget.loadingNextPage) {
        _beforeLoading = null;
      }
      return;
    }
    if (oldWidget.pageId != null &&
        widget.pageId != null &&
        !MediaQuery.disableAnimationsOf(context)) {
      // 응답 대기 중 표시된 스피너 대신, 읽던 장을 그대로 넘긴다.
      _previous = _beforeLoading ?? oldWidget.child;
      _turn.forward(from: 0);
    } else {
      _turn.stop();
      _previous = null;
    }
    _beforeLoading = null;
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previous = _previous;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final current = Padding(padding: _contentPadding, child: widget.child);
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
          child: CustomPaint(
            painter: _PaperPainter(widget.color),
            foregroundPainter: const _BindingPainter(),
            child: IgnorePointer(
              ignoring: previous != null,
              child: ExcludeFocus(
                excluding: previous != null,
                child: Stack(
                  children: [
                    AnimatedBuilder(
                      animation: _turn,
                      child: reduceMotion
                          ? current
                          : AnimatedSize(
                              duration: const Duration(milliseconds: 180),
                              alignment: Alignment.topLeft,
                              child: current,
                            ),
                      builder: (context, page) {
                        double? progress;
                        if (!reduceMotion) {
                          if (previous != null) {
                            progress = _turn.value;
                          } else if (_beforeLoading != null) {
                            progress = 0;
                          }
                        }
                        return _PageExtent(progress: progress, child: page!);
                      },
                    ),
                    if (previous != null)
                      Positioned.fill(
                        child: ExcludeSemantics(
                          child: LayoutBuilder(
                            builder: (context, constraints) => AnimatedBuilder(
                              animation: _turn,
                              child: TickerMode(
                                enabled: false,
                                child: RepaintBoundary(
                                  child: CustomPaint(
                                    painter: _PaperPainter(widget.color),
                                    child: OverflowBox(
                                      alignment: Alignment.topLeft,
                                      minHeight: 0,
                                      maxHeight: double.infinity,
                                      child: Padding(
                                        padding: _contentPadding,
                                        child: previous,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              builder: (context, sheet) {
                                final fold = _PageFold(
                                  constraints.biggest,
                                  Curves.easeInOutSine.transform(_turn.value),
                                );
                                return CustomPaint(
                                  foregroundPainter: _FoldPainter(fold),
                                  child: ClipPath(
                                    clipper: _TurnClipper(fold),
                                    child: sheet,
                                  ),
                                );
                              },
                            ),
                          ),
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

const _contentPadding = EdgeInsets.fromLTRB(35, 22, 16, 20);

/// 두 미션의 글 길이가 다를 때도 노트의 높이를 페이지 넘김 시간에 맞춘다.
class _PageExtent extends SingleChildRenderObjectWidget {
  const _PageExtent({required this.progress, required super.child});
  final double? progress;

  @override
  _RenderPageExtent createRenderObject(BuildContext context) =>
      _RenderPageExtent(progress);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPageExtent renderObject,
  ) {
    renderObject.progress = progress;
  }
}

class _RenderPageExtent extends RenderProxyBox {
  _RenderPageExtent(this._progress);
  double? _progress, _lastHeight, _startHeight;

  set progress(double? value) {
    if (_progress == value) return;
    if (value != null && (_progress == null || value < _progress!)) {
      _startHeight = _lastHeight;
    }
    _progress = value;
    markNeedsLayout();
  }

  Size _pageSize(Size target, BoxConstraints constraints) {
    final progress = _progress;
    final from = _startHeight;
    if (progress == null || from == null) return target;
    // 이전 버튼 위로 종이가 지나간 뒤에만 높이를 줄인다. 커질 때는 새 장이 드러나며 펼쳐진다.
    final curve = target.height < from
        ? const Interval(.64, 1, curve: Curves.easeInOutSine)
        : Curves.easeInOutSine;
    final height = ui.lerpDouble(
      from,
      target.height,
      curve.transform(progress),
    )!;
    return constraints.constrain(Size(target.width, height));
  }

  @override
  void performLayout() {
    super.performLayout();
    size = _pageSize(size, constraints);
    _lastHeight = size.height;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _pageSize(super.computeDryLayout(constraints), constraints);
}

/// 우하단에서 출발한 접힘선이 왼쪽 제본에 가까워지며 수직으로 선다.
class _PageFold {
  _PageFold(this.size, this.progress);

  final Size size;
  final double progress;
  late final angle = math.atan2(size.width * .52, size.height) * (1 - progress);
  late final normal = Offset(math.cos(angle), math.sin(angle));
  late final ridge =
      (normal.dx * size.width + normal.dy * size.height) * (1 - progress);
  late final radius =
      math.min(26.0, size.width * .065) * math.sin(math.pi * progress);

  double distance(Offset p) => normal.dx * p.dx + normal.dy * p.dy - ridge;

  /// 접힘선의 양쪽을 같은 교점으로 나눠 앞면과 뒷면이 벌어지지 않게 한다.
  List<Offset> half({required bool lifted}) {
    final rect = Offset.zero & size;
    final corners = [
      rect.topLeft,
      rect.topRight,
      rect.bottomRight,
      rect.bottomLeft,
    ];
    final points = <Offset>[];
    var a = corners.last;
    for (final b in corners) {
      final da = distance(a), db = distance(b);
      if ((da > 0) != (db > 0)) {
        points.add(Offset.lerp(a, b, da / (da - db))!);
      }
      if ((db > 0) == lifted) points.add(b);
      a = b;
    }
    return points;
  }

  // 접힘선 가까이에서는 종이가 세워져 뒷면의 줄 간격도 좁아진다.
  Offset project(Offset p) {
    final d = math.max(0.0, distance(p));
    final bend = radius < .001 ? 0.0 : radius * (1 - math.exp(-d / radius));
    return p - normal * (d + .76 * (d - bend));
  }

  void addBentEdge(Path path, Offset from, Offset to) {
    final segments = ((to - from).distance / 24).ceil().clamp(1, 40);
    for (var i = 1; i <= segments; i++) {
      final p = project(Offset.lerp(from, to, i / segments)!);
      path.lineTo(p.dx, p.dy);
    }
  }
}

class _TurnClipper extends CustomClipper<Path> {
  const _TurnClipper(this.fold);
  final _PageFold fold;

  @override
  Path getClip(Size size) => Path()..addPolygon(fold.half(lifted: false), true);

  @override
  bool shouldReclip(_TurnClipper old) =>
      old.fold.progress != fold.progress || old.fold.size != fold.size;
}

class _FoldPainter extends CustomPainter {
  const _FoldPainter(this.fold);
  final _PageFold fold;

  @override
  void paint(Canvas canvas, Size size) {
    if (fold.progress <= 0 || fold.progress >= 1 || size.isEmpty) return;
    final lifted = fold.half(lifted: true);
    if (lifted.length < 3 || fold.radius < .02) return;
    final start = fold.project(lifted.last);
    final back = Path()..moveTo(start.dx, start.dy);
    var last = lifted.last;
    for (final p in lifted) {
      fold.addBentEdge(back, last, p);
      last = p;
    }
    back.close();
    final crest = fold.normal * fold.ridge;
    final paper = Paint()
      ..shader = ui.Gradient.linear(
        crest - fold.normal * (fold.radius * 2.6),
        crest,
        const [
          Color(0xFFF6F2E7),
          Color(0xFFE6E0D3),
          Color(0xFFFCFAF2),
          Color(0xFFD3CCBC),
        ],
        const [0, .49, .84, 1],
      );
    canvas.drawShadow(back, const Color(0x70504940), fold.radius * .24, false);
    canvas.drawPath(back, paper);

    // 앞면과 같은 간격의 줄이 접힌 모서리를 따라 반대쪽으로 휜다.
    canvas.save();
    canvas.clipPath(back);
    final lines = Path();
    for (double y = 38; y < size.height; y += 30) {
      final x = (fold.ridge - y * fold.normal.dy) / fold.normal.dx;
      if (x >= size.width) continue;
      final a = Offset(math.max(0, x), y);
      final p = fold.project(a);
      lines.moveTo(p.dx, p.dy);
      fold.addBentEdge(lines, a, Offset(size.width, y));
    }
    canvas.drawPath(
      lines,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x478F9D9B)
        ..strokeWidth = .75,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FoldPainter old) =>
      old.fold.progress != fold.progress || old.fold.size != fold.size;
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

    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) => oldDelegate.color != color;
}

// 제본과 책갈피는 책 위에 그대로 남는다.
class _BindingPainter extends CustomPainter {
  const _BindingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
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
  }

  @override
  bool shouldRepaint(_BindingPainter oldDelegate) => false;
}
