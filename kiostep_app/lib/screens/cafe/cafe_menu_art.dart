import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/mock/mock_cafe_data.dart';
import 'cafe_widgets.dart';

/// 메뉴 사진 자리.
///
/// 1. `assets/menu/<메뉴 id>.png` 사진이 있으면 그 사진을 보여 준다.
/// 2. 없으면 메뉴에 맞게 그린 그림을 보여 준다. 메뉴마다 색과 모양이 다르고,
///    컵에는 그 카페 색의 띠를 둘러 어느 카페 것인지 구별된다.
/// 3. 그림도 없는 메뉴(서버에 새로 생긴 메뉴 등)는 이모지를 보여 준다.
///
/// 따뜻하게 고른 메뉴는 `assets/menu/<메뉴 id>-hot.png`(따뜻한 잔 사진)가 있으면 그 사진을 쓴다.
class MenuPhoto extends StatelessWidget {
  const MenuPhoto({
    super.key,
    required this.item,
    this.size = 72,
    this.temperature,
  });

  final MenuItem item;
  final double size;

  /// 고른 온도. 따뜻한 것이면 따뜻한 잔 사진을 먼저 찾는다.
  final Temperature? temperature;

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
            if (temperature == Temperature.hot)
              Image.asset(
                'assets/menu/${item.id}-hot.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }
}

enum _ArtKind { cup, mug, cake, bread, cookie, cone, waffle }

/// 메뉴 하나를 어떻게 그릴지. [MenuItem.art]에 적힌 글에서 읽는다.
///
/// 글 모양: `모양;색1;색2;표시` (예: `cup;8C5B3A;F4E8D8;cb`)
/// - 모양: cup(포장 컵) | mug(따뜻한 잔) | cake | bread | cookie | cone(아이스크림) | waffle
/// - 색1·색2: 컵은 음료의 위·아래 색, 케이크는 윗면·옆면, 빵은 겉·속, 쿠키는 바탕·알갱이
/// - 표시: c 휘핑크림 · s 과일 조각(빵은 소금) · b 큰 컵 · n 얼음 없음(갈아 만든 음료)
///         · d 시럽 줄(빵은 속 재료, 쿠키는 마카롱) · f 우유 거품
class _ArtSpec {
  const _ArtSpec(
    this.kind, {
    required this.top,
    required this.bottom,
    this.flags = '',
    this.band,
  });

  final _ArtKind kind;
  final Color top;
  final Color bottom;
  final String flags;

  /// 컵에 두르는 띠 색(카페마다 다르다). 없으면 띠를 그리지 않는다.
  final Color? band;

  bool get cream => flags.contains('c');
  bool get slice => flags.contains('s');
  bool get big => flags.contains('b');
  bool get ice => !flags.contains('n');
  bool get drizzle => flags.contains('d');
  bool get foam => flags.contains('f');

  /// [item]의 그림 정보. 그림이 정해지지 않았거나 읽을 수 없으면 null(이모지를 쓴다).
  static _ArtSpec? of(MenuItem item) {
    return _parse(item.art, item.brandId) ??
        // 서버가 예전 그림 이름을 주면, 앱에 넣어 둔 같은 메뉴의 그림을 쓴다.
        _parse(_bundledArt[item.id], item.brandId);
  }

  static final Map<String, String?> _bundledArt = {
    for (final m in MockCafeData.items) m.id: m.art,
  };

  static _ArtSpec? _parse(String? art, String brandId) {
    final parts = art?.split(';');
    if (parts == null || parts.length < 3) return null;
    _ArtKind? kind;
    for (final k in _ArtKind.values) {
      if (k.name == parts[0]) kind = k;
    }
    final top = int.tryParse(parts[1], radix: 16);
    final bottom = int.tryParse(parts[2], radix: 16);
    if (kind == null || top == null || bottom == null) return null;
    return _ArtSpec(
      kind,
      top: Color(0xFF000000 | top),
      bottom: Color(0xFF000000 | bottom),
      flags: parts.length > 3 ? parts[3] : '',
      band: CafeBrand.byId(brandId)?.brandColor,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _ArtSpec &&
      other.kind == kind &&
      other.top == top &&
      other.bottom == bottom &&
      other.flags == flags &&
      other.band == band;

  @override
  int get hashCode => Object.hash(kind, top, bottom, flags, band);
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
      case _ArtKind.cup:
        _icedCup(canvas, s);
      case _ArtKind.mug:
        _mug(canvas, s);
      case _ArtKind.cake:
        _cake(canvas, s);
      case _ArtKind.bread:
        _bread(canvas, s);
      case _ArtKind.cookie:
        _cookie(canvas, s);
      case _ArtKind.cone:
        _cone(canvas, s);
      case _ArtKind.waffle:
        _waffle(canvas, s);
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
    // 큰 컵(메가리카노·빽사이즈·빅포즈)은 더 높고 넓게 그린다.
    final topY = (spec.big ? 0.17 : 0.24) * s;
    final botY = 0.90 * s;
    final topHalf = (spec.big ? 0.30 : 0.23) * s;
    final botHalf = (spec.big ? 0.22 : 0.17) * s;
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
    // 카페 색 띠(컵 홀더 자리)
    final band = spec.band;
    if (band != null) {
      canvas.drawRect(
        Rect.fromLTRB(0, 0.60 * s, s, 0.76 * s),
        Paint()..color = band.withValues(alpha: 0.92),
      );
    }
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
    for (final (dx, y, w, turn) in spec.ice ? cubes : const <(double, double, double, double)>[]) {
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
      if (spec.drizzle) {
        // 크림 위에 뿌린 시럽 줄
        final syrup = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.022 * s
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(spec.top, const Color(0xFF000000), 0.25)!;
        canvas.drawPath(
          Path()
            ..moveTo(cx - 0.16 * s, topY - 0.02 * s)
            ..lineTo(cx - 0.08 * s, topY - 0.10 * s)
            ..lineTo(cx, topY - 0.03 * s)
            ..lineTo(cx + 0.08 * s, topY - 0.10 * s)
            ..lineTo(cx + 0.16 * s, topY - 0.02 * s),
          syrup,
        );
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
    if (spec.foam) {
      // 우유 거품
      canvas.drawOval(
        rim.deflate(0.07 * s),
        Paint()..color = const Color(0xE6FFFFFF),
      );
    }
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
      Paint()..color = spec.bottom,
    );
    canvas.drawPath(
      quad([(0.18, 0.70), (0.82, 0.64), (0.82, 0.70), (0.18, 0.76)]),
      Paint()..color = const Color(0xFFB0773A),
    );
    canvas.drawPath(
      quad([(0.18, 0.50), (0.60, 0.30), (0.82, 0.44)]),
      Paint()..color = spec.top,
    );
    if (spec.cream) {
      // 가운데 크림 층
      canvas.drawPath(
        quad([(0.18, 0.59), (0.82, 0.53), (0.82, 0.57), (0.18, 0.63)]),
        Paint()..color = const Color(0xFFFFF8EC),
      );
    }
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
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [spec.top, Color.lerp(spec.top, const Color(0xFF000000), 0.25)!],
        ).createShader(loaf),
    );
    if (spec.drizzle) {
      // 빵 사이에 낀 속 재료(사라다·소세지·크림)
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0.5 * s, 0.57 * s),
            width: 0.62 * s,
            height: 0.09 * s,
          ),
          Radius.circular(0.04 * s),
        ),
        Paint()..color = spec.bottom,
      );
      return;
    }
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
    for (final (x, y) in !spec.slice ? const <(double, double)>[] : const [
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
    if (spec.drizzle) {
      // 마카롱: 과자 두 장 사이에 크림
      for (final (y, c) in [
        (0.66, spec.top),
        (0.56, spec.bottom),
        (0.46, spec.top),
      ]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(0.5 * s, y * s),
              width: (y == 0.56 ? 0.50 : 0.58) * s,
              height: (y == 0.56 ? 0.08 : 0.17) * s,
            ),
            Radius.circular(0.08 * s),
          ),
          Paint()..color = c,
        );
      }
      return;
    }
    final center = Offset(0.5 * s, 0.53 * s);
    canvas.drawCircle(
      center,
      0.30 * s,
      Paint()..color = Color.lerp(spec.top, const Color(0xFF000000), 0.18)!,
    );
    canvas.drawCircle(center, 0.275 * s, Paint()..color = spec.top);
    final chip = Paint()..color = spec.bottom;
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

  /// 콘에 올린 소프트 아이스크림.
  void _cone(Canvas canvas, double s) {
    _shadow(canvas, s, 0.92 * s, 0.3 * s);
    canvas.drawPath(
      Path()
        ..moveTo(0.34 * s, 0.52 * s)
        ..lineTo(0.66 * s, 0.52 * s)
        ..lineTo(0.5 * s, 0.92 * s)
        ..close(),
      Paint()..color = spec.bottom,
    );
    final swirl = Paint()..color = spec.top;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.008 * s
      ..color = const Color(0x22000000);
    for (final (y, w) in const [(0.48, 0.42), (0.36, 0.32), (0.25, 0.22), (0.16, 0.12)]) {
      final blob = Rect.fromCenter(
        center: Offset(0.5 * s, y * s),
        width: w * s,
        height: 0.15 * s,
      );
      canvas.drawOval(blob, swirl);
      canvas.drawOval(blob, edge);
    }
  }

  /// 격자무늬 와플(크로플).
  void _waffle(Canvas canvas, double s) {
    _shadow(canvas, s, 0.80 * s, 0.7 * s);
    final body = RRect.fromRectAndRadius(
      Rect.fromLTRB(0.18 * s, 0.30 * s, 0.82 * s, 0.76 * s),
      Radius.circular(0.10 * s),
    );
    canvas.drawRRect(body, Paint()..color = spec.top);
    final groove = Paint()
      ..strokeWidth = 0.025 * s
      ..color = spec.bottom;
    for (final t in const [0.34, 0.50, 0.66]) {
      canvas.drawLine(Offset(t * s, 0.34 * s), Offset(t * s, 0.72 * s), groove);
    }
    for (final t in const [0.42, 0.53, 0.64]) {
      canvas.drawLine(Offset(0.22 * s, t * s), Offset(0.78 * s, t * s), groove);
    }
  }

  @override
  bool shouldRepaint(_MenuArtPainter oldDelegate) => oldDelegate.spec != spec;
}
