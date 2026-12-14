import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 공항 셀프 체크인 키오스크의 여권 스캐너 그림.
///
/// 실제 키오스크처럼 넓은 유리판 위에 여권을 펼쳐, 사진이 있는 면을 아래로 엎어 올려놓는 모습이다.
/// 카드처럼 틈에 꽂는 것이 아니라는 것이 한눈에 보이게, 유리판을 비스듬히 내려다본 모양으로 그린다.
/// - 기다릴 때: 펼친 여권이 유리판 위에 떠 있고, 내려놓을 자리(점선)와 안쪽 끝 꺾쇠(노란색)가 보인다.
/// - 읽을 때([scanning]): 여권이 유리판에 내려앉고, 초록 빛줄기가 유리판을 한 번 훑고 지나간다.
class PassportScanner extends StatelessWidget {
  const PassportScanner({
    super.key,
    required this.scanning,
    required this.placeLabel,
    this.coverTitle = '대한민국 여권',
  });

  /// 여권을 읽는 중인지.
  final bool scanning;

  /// 유리판의 점선 안 글자(예: "여기에 펼쳐 놓기").
  final String placeLabel;

  /// 여권 겉표지 글자.
  final String coverTitle;

  static const _body = Color(0xFF2B3440);
  static const _glassTop = Color(0xFF1B2535);
  static const _glassBottom = Color(0xFF2C3B52);
  static const _guide = Color(0xFFE8C96A);
  static const _cover = Color(0xFF1F3A68);
  static const _scanLight = Color(0xFF6CF08A);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final move = still ? Duration.zero : const Duration(milliseconds: 380);
    return ExcludeSemantics(
      child: SizedBox(
        height: 190,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(constraints.maxWidth, 320.0);
            final bedW = width;
            const bedH = 150.0;
            final passW = bedW * .62;
            final passH = passW * .7;
            return Center(
              child: SizedBox(
                width: bedW,
                height: 190,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    // 유리판을 비스듬히 내려다본 스캐너 바닥.
                    Positioned(
                      bottom: 0,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0016)
                          ..rotateX(0.62),
                        child: Container(
                          width: bedW,
                          height: bedH,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _body,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 10,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              children: [
                                // 유리.
                                Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [_glassTop, _glassBottom],
                                    ),
                                  ),
                                ),
                                // 여권을 놓는 자리(점선)와 안쪽 끝 표시.
                                Center(
                                  child: CustomPaint(
                                    painter: _PlacePainter(color: _guide),
                                    child: SizedBox(
                                      width: passW + 10,
                                      height: passH * .78 + 10,
                                      child: Center(
                                        child: AnimatedOpacity(
                                          opacity: scanning ? 0 : 1,
                                          duration: move,
                                          child: Text(
                                            placeLabel,
                                            textScaler: TextScaler.noScaling,
                                            style: const TextStyle(
                                              color: _guide,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // 읽는 동안 초록 빛줄기가 위에서 아래로 한 번 훑는다.
                                if (scanning && !still)
                                  TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: 1),
                                    duration: const Duration(milliseconds: 1200),
                                    builder: (context, t, _) => Align(
                                      alignment: Alignment(0, -1 + 2 * t),
                                      child: Container(
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: _scanLight.withValues(alpha: .85),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _scanLight.withValues(alpha: .7),
                                              blurRadius: 14,
                                              spreadRadius: 4,
                                            ),
                                          ],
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
                    // 펼친 여권(사진 면이 아래). 기다릴 때는 떠 있고, 읽을 때는 유리판에 내려앉는다.
                    AnimatedPositioned(
                      duration: move,
                      curve: Curves.easeOutCubic,
                      bottom: scanning ? 38 : 84,
                      child: AnimatedScale(
                        duration: move,
                        curve: Curves.easeOutCubic,
                        scale: scanning ? .92 : 1,
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.0016)
                            ..rotateX(scanning ? 0.62 : 0.35),
                          child: _OpenPassport(
                            width: passW,
                            height: passH * .78,
                            title: coverTitle,
                            lifted: !scanning,
                          ),
                        ),
                      ),
                    ),
                    // 기다릴 때 내려놓으라는 화살표.
                    if (!scanning)
                      Positioned(
                        bottom: 62,
                        right: (bedW - passW) / 2 - 34,
                        child: const Icon(
                          Icons.south_rounded,
                          size: 30,
                          color: _guide,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 펼친 여권을 위에서 본 모습. 사진 면을 아래로 엎었으니 겉표지(앞·뒤)가 보인다.
class _OpenPassport extends StatelessWidget {
  const _OpenPassport({
    required this.width,
    required this.height,
    required this.title,
    required this.lifted,
  });

  final double width;
  final double height;
  final String title;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFE8C96A);
    final half = (width - 4) / 2;
    Widget cover({required bool front}) => Container(
      width: half,
      height: height,
      decoration: BoxDecoration(
        color: PassportScanner._cover,
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(front ? 2 : 8),
          right: Radius.circular(front ? 8 : 2),
        ),
      ),
      child: front
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: half * .32,
                  height: half * .32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: gold, width: 2),
                  ),
                  child: const Icon(Icons.public, color: gold, size: 18),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    color: gold,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Text(
                  'PASSPORT',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    color: gold,
                    fontSize: 9,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            )
          : null,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: const Color(0x55000000),
            blurRadius: lifted ? 18 : 4,
            offset: Offset(0, lifted ? 16 : 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          cover(front: false),
          // 펼친 가운데(책등).
          Container(width: 4, height: height, color: const Color(0xFF142848)),
          cover(front: true),
        ],
      ),
    );
  }
}

/// 여권을 놓는 자리: 점선 테두리와 안쪽 끝(왼쪽 위) 꺾쇠.
class _PlacePainter extends CustomPainter {
  const _PlacePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final dash = Paint()
      ..color = color.withValues(alpha: .75)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final rect = Offset.zero & size;
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)));
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 7), dash);
        d += 12;
      }
    }
    final corner = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(0, 18)
        ..lineTo(0, 0)
        ..lineTo(18, 0),
      corner,
    );
  }

  @override
  bool shouldRepaint(_PlacePainter oldDelegate) => oldDelegate.color != color;
}
