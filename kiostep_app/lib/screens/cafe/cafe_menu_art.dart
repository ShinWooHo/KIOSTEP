import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/cafe_models.dart';
import 'cafe_widgets.dart';

/// 메뉴 사진 자리.
///
/// 1. `assets/menu/<메뉴 id>.png` 사진이 있으면 그 사진을 보여 준다.
/// 2. 없으면 메뉴에 맞게 그린 그림(컵·잔·디저트)을 보여 준다.
/// 3. 그림도 없는 메뉴(서버에 새로 생긴 메뉴 등)는 이모지를 보여 준다.
class MenuPhoto extends StatelessWidget {
  const MenuPhoto({super.key, required this.item, this.size = 72});

  final MenuItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final spec = _ArtSpec.of(item);
    if (spec == null) return MenuThumb(emoji: item.emoji, size: size);
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.2),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 사진이 없을 때 보이는 그림. 사진이 있으면 그 아래에 가려진다.
            CustomPaint(painter: _MenuArtPainter(spec)),
            Image.asset(
              'assets/menu/${item.id}.png',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ArtKind { icedCup, mug, cake, bread, cookie }

/// 메뉴 하나를 어떻게 그릴지.
class _ArtSpec {
  const _ArtSpec(
    this.kind, {
    this.top = const Color(0xFF4A2A18),
    this.bottom = const Color(0xFF2B170C),
    this.cream = false,
    this.slice = false,
  });

  final _ArtKind kind;

  /// 음료 색. 컵은 위에서 아래로 [top] → [bottom]으로 이어진다(라떼의 층).
  final Color top;
  final Color bottom;

  /// 위에 휘핑크림을 올린다.
  final bool cream;

  /// 레몬·유자 조각을 곁들인다.
  final bool slice;

  static const Map<String, _ArtSpec> _byId = {
    'americano': _ArtSpec(_ArtKind.icedCup),
    'decaf': _ArtSpec(
      _ArtKind.icedCup,
      top: Color(0xFF5E3A22),
      bottom: Color(0xFF38200F),
    ),
    'latte': _ArtSpec(
      _ArtKind.icedCup,
      top: Color(0xFF8C5B3A),
      bottom: Color(0xFFF4E8D8),
    ),
    'vanilla': _ArtSpec(
      _ArtKind.icedCup,
      top: Color(0xFFA47247),
      bottom: Color(0xFFF8EDCF),
    ),
    'mocha': _ArtSpec(
      _ArtKind.icedCup,
      top: Color(0xFF6A4029),
      bottom: Color(0xFF3A2015),
      cream: true,
    ),
    'green': _ArtSpec(_ArtKind.mug, top: Color(0xFFA6C25A)),
    'citron': _ArtSpec(_ArtKind.mug, top: Color(0xFFF2C744), slice: true),
    'jujube': _ArtSpec(_ArtKind.mug, top: Color(0xFF8E3B2B)),
    'ginger': _ArtSpec(_ArtKind.mug, top: Color(0xFFDDAA48)),
    'choco': _ArtSpec(
      _ArtKind.icedCup,
      top: Color(0xFF7A4A2E),
      bottom: Color(0xFF4A2A1A),
      cream: true,
    ),
    'strawberry': _ArtSpec(
      _ArtKind.icedCup,
      top: Color(0xFFFCEBEE),
      bottom: Color(0xFFE4566A),
    ),
    'ade': _ArtSpec(
      _ArtKind.icedCup,
      top: Color(0xFFFAF2B0),
      bottom: Color(0xFFF1D54A),
      slice: true,
    ),
    'cake': _ArtSpec(_ArtKind.cake),
    'bread': _ArtSpec(_ArtKind.bread),
    'cookie': _ArtSpec(_ArtKind.cookie),
  };

  static _ArtSpec? of(MenuItem item) => _byId[item.id];
}

class _MenuArtPainter extends CustomPainter {
  const _MenuArtPainter(this.spec);

  final _ArtSpec spec;

  static const _white = Color(0xFFFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    // 사진관 배경 같은 옅은 바탕.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF7F4EE), Color(0xFFE6DFD3)],
        ).createShader(Offset.zero & size),
    );
    switch (spec.kind) {
      case _ArtKind.icedCup:
        _icedCup(canvas, s);
      case _ArtKind.mug:
        _mug(canvas, s);
      case _ArtKind.cake:
        _cake(canvas, s);
      case _ArtKind.bread:
        _bread(canvas, s);
      case _ArtKind.cookie:
        _cookie(canvas, s);
    }
  }

  void _shadow(Canvas canvas, double s, double y, double width) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0.5 * s, y),
        width: width,
        height: 0.07 * s,
      ),
      Paint()..color = const Color(0x26000000),
    );
  }

  void _citrusSlice(Canvas canvas, Offset center, double r) {
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFFF2B705));
    canvas.drawCircle(
      center,
      r * 0.78,
      Paint()..color = const Color(0xFFFFE680),
    );
    final line = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = r * 0.12;
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      canvas.drawLine(
        center,
        center + Offset(math.cos(a), math.sin(a)) * r * 0.74,
        line,
      );
    }
  }

  /// 투명한 포장 컵에 담긴 차가운 음료.
  void _icedCup(Canvas canvas, double s) {
    final cx = 0.5 * s;
    final topY = 0.22 * s;
    final botY = 0.90 * s;
    final topHalf = 0.25 * s;
    final botHalf = 0.18 * s;
    final r = 0.05 * s;
    final cup = Path()
      ..moveTo(cx - topHalf, topY)
      ..lineTo(cx + topHalf, topY)
      ..lineTo(cx + botHalf, botY - r)
      ..quadraticBezierTo(cx + botHalf, botY, cx + botHalf - r, botY)
      ..lineTo(cx - botHalf + r, botY)
      ..quadraticBezierTo(cx - botHalf, botY, cx - botHalf, botY - r)
      ..close();

    _shadow(canvas, s, botY + 0.005 * s, 0.5 * s);

    // 빨대: 컵 밖으로 나온 부분까지 먼저 그리고, 컵 안쪽은 음료에 잠겨 보이게 덮는다.
    canvas.drawLine(
      Offset(cx + 0.10 * s, 0.05 * s),
      Offset(cx + 0.02 * s, 0.70 * s),
      Paint()
        ..color = const Color(0xFF2F2F2F)
        ..strokeWidth = 0.035 * s
        ..strokeCap = StrokeCap.round,
    );

    canvas.save();
    canvas.clipPath(cup);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, s, s),
      Paint()..color = const Color(0x99FFFFFF),
    );
    final liquidTop = topY + 0.08 * s;
    final liquid = Rect.fromLTRB(0, liquidTop, s, botY);
    canvas.drawRect(
      liquid,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [spec.top, spec.top, spec.bottom],
          stops: const [0, 0.3, 1],
        ).createShader(liquid),
    );
    // 얼음
    final iceFill = Paint()..color = const Color(0x52FFFFFF);
    final iceEdge = Paint()
      ..color = const Color(0x80FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.008 * s;
    const cubes = [
      (-0.15, 0.33, 0.13, -0.2),
      (0.03, 0.31, 0.14, 0.25),
      (-0.06, 0.46, 0.13, 0.1),
      (0.08, 0.50, 0.11, -0.3),
    ];
    for (final (dx, y, w, turn) in cubes) {
      canvas.save();
      canvas.translate(cx + dx * s + w * s / 2, y * s + w * s / 2);
      canvas.rotate(turn);
      final cube = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * s, height: w * s),
        Radius.circular(0.025 * s),
      );
      canvas.drawRRect(cube, iceFill);
      canvas.drawRRect(cube, iceEdge);
      canvas.restore();
    }
    // 컵 왼쪽의 빛 반사
    canvas.drawRect(
      Rect.fromLTWH(cx - topHalf + 0.06 * s, topY, 0.045 * s, botY - topY),
      Paint()..color = const Color(0x40FFFFFF),
    );
    canvas.restore();

    canvas.drawPath(
      cup,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.012 * s
        ..color = const Color(0x40000000),
    );

    if (spec.cream) {
      final cream = Paint()..color = _white;
      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.008 * s
        ..color = const Color(0x22000000);
      for (final (dx, dy, cr) in const [
        (-0.13, 0.0, 0.10),
        (0.12, 0.0, 0.10),
        (0.0, -0.06, 0.12),
      ]) {
        final center = Offset(cx + dx * s, topY + dy * s);
        canvas.drawCircle(center, cr * s, cream);
        canvas.drawCircle(center, cr * s, edge);
      }
    } else {
      // 컵 뚜껑
      final lid = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          cx - topHalf - 0.025 * s,
          topY - 0.04 * s,
          cx + topHalf + 0.025 * s,
          topY + 0.012 * s,
        ),
        Radius.circular(0.02 * s),
      );
      canvas.drawRRect(lid, Paint()..color = const Color(0xF2FFFFFF));
      canvas.drawRRect(
        lid,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.01 * s
          ..color = const Color(0x33000000),
      );
    }
    if (spec.slice) {
      _citrusSlice(
        canvas,
        Offset(cx - topHalf + 0.02 * s, topY + 0.01 * s),
        0.10 * s,
      );
    }
  }

  /// 받침에 올린 따뜻한 차 한 잔.
  void _mug(Canvas canvas, double s) {
    // 받침
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0.48 * s, 0.86 * s),
        width: 0.74 * s,
        height: 0.12 * s,
      ),
      Paint()..color = const Color(0xFFFDFDFB),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0.48 * s, 0.86 * s),
        width: 0.74 * s,
        height: 0.12 * s,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.01 * s
        ..color = const Color(0x26000000),
    );
    // 손잡이
    canvas.drawArc(
      Rect.fromLTWH(0.60 * s, 0.50 * s, 0.22 * s, 0.22 * s),
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.05 * s
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFE9E7E1),
    );
    // 몸통
    final body = Path()
      ..moveTo(0.22 * s, 0.42 * s)
      ..lineTo(0.72 * s, 0.42 * s)
      ..quadraticBezierTo(0.72 * s, 0.84 * s, 0.47 * s, 0.84 * s)
      ..quadraticBezierTo(0.22 * s, 0.84 * s, 0.22 * s, 0.42 * s)
      ..close();
    final bodyRect = Rect.fromLTRB(0.22 * s, 0.42 * s, 0.72 * s, 0.84 * s);
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFE4E1DA)],
        ).createShader(bodyRect),
    );
    // 잔 입구와 차
    final rim = Rect.fromLTRB(0.22 * s, 0.35 * s, 0.72 * s, 0.49 * s);
    canvas.drawOval(rim, Paint()..color = const Color(0xFFF4F2EC));
    canvas.drawOval(rim.deflate(0.025 * s), Paint()..color = spec.top);
    canvas.drawOval(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.008 * s
        ..color = const Color(0x26000000),
    );
    if (spec.slice) {
      _citrusSlice(canvas, Offset(0.42 * s, 0.42 * s), 0.055 * s);
    }
    // 김
    final steam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.02 * s
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x66A8A29A);
    for (final x in const [0.38, 0.54]) {
      canvas.drawPath(
        Path()
          ..moveTo(x * s, 0.30 * s)
          ..quadraticBezierTo((x + 0.05) * s, 0.23 * s, x * s, 0.18 * s)
          ..quadraticBezierTo((x - 0.05) * s, 0.13 * s, x * s, 0.08 * s),
        steam,
      );
    }
  }

  /// 접시에 올린 치즈케이크 한 조각.
  void _cake(Canvas canvas, double s) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0.5 * s, 0.76 * s),
        width: 0.84 * s,
        height: 0.18 * s,
      ),
      Paint()..color = const Color(0xFFFDFDFB),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0.5 * s, 0.76 * s),
        width: 0.84 * s,
        height: 0.18 * s,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.01 * s
        ..color = const Color(0x26000000),
    );
    Path quad(List<(double, double)> p) {
      final path = Path()..moveTo(p.first.$1 * s, p.first.$2 * s);
      for (final (x, y) in p.skip(1)) {
        path.lineTo(x * s, y * s);
      }
      return path..close();
    }

    // 앞면(치즈), 바닥(과자), 윗면(구운 색)
    canvas.drawPath(
      quad([(0.18, 0.50), (0.82, 0.44), (0.82, 0.70), (0.18, 0.76)]),
      Paint()..color = const Color(0xFFF8E2A0),
    );
    canvas.drawPath(
      quad([(0.18, 0.70), (0.82, 0.64), (0.82, 0.70), (0.18, 0.76)]),
      Paint()..color = const Color(0xFFB0773A),
    );
    canvas.drawPath(
      quad([(0.18, 0.50), (0.60, 0.30), (0.82, 0.44)]),
      Paint()..color = const Color(0xFFE2A84C),
    );
  }

  /// 소금빵.
  void _bread(Canvas canvas, double s) {
    _shadow(canvas, s, 0.76 * s, 0.7 * s);
    final loaf = Rect.fromCenter(
      center: Offset(0.5 * s, 0.56 * s),
      width: 0.72 * s,
      height: 0.40 * s,
    );
    canvas.drawOval(
      loaf,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE6A94F), Color(0xFFB56F27)],
        ).createShader(loaf),
    );
    // 말아 올린 결
    final ridge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.02 * s
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x66FFE2A8);
    for (final x in const [0.34, 0.50, 0.66]) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(x * s, 0.56 * s),
          width: 0.16 * s,
          height: 0.36 * s,
        ),
        -math.pi / 2,
        math.pi * 0.9,
        false,
        ridge,
      );
    }
    // 소금
    final salt = Paint()..color = _white;
    for (final (x, y) in const [
      (0.40, 0.46),
      (0.47, 0.42),
      (0.55, 0.47),
      (0.61, 0.43),
      (0.50, 0.50),
    ]) {
      canvas.drawCircle(Offset(x * s, y * s), 0.012 * s, salt);
    }
  }

  /// 초코칩 쿠키.
  void _cookie(Canvas canvas, double s) {
    _shadow(canvas, s, 0.84 * s, 0.6 * s);
    final center = Offset(0.5 * s, 0.53 * s);
    canvas.drawCircle(
      center,
      0.30 * s,
      Paint()..color = const Color(0xFFB37A3E),
    );
    canvas.drawCircle(
      center,
      0.275 * s,
      Paint()..color = const Color(0xFFD29A58),
    );
    final chip = Paint()..color = const Color(0xFF4A2A18);
    for (final (x, y, r) in const [
      (0.40, 0.42, 0.035),
      (0.58, 0.40, 0.030),
      (0.64, 0.55, 0.035),
      (0.50, 0.56, 0.032),
      (0.36, 0.60, 0.030),
      (0.54, 0.70, 0.034),
      (0.42, 0.72, 0.026),
    ]) {
      canvas.drawCircle(Offset(x * s, y * s), r * s, chip);
    }
  }

  @override
  bool shouldRepaint(_MenuArtPainter oldDelegate) => oldDelegate.spec != spec;
}
