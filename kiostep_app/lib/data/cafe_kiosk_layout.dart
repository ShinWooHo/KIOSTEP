import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'cafe_models.dart';

/// 연습할 수 있는 카페 한 곳. 시연용으로 실제 저가 커피 세 곳의 이름·메뉴·값을 쓴다.
/// 간판 색은 각 매장의 색 느낌을 따랐고, 로고와 메뉴 사진은 쓰지 않는다(앱이 그린 그림을 쓴다).
class CafeBrand {
  const CafeBrand({
    required this.id,
    required this.name,
    required this.mark,
    required this.tagline,
    required this.color,
    required this.brandColor,
    required this.onBrand,
  });

  /// 서버와 같은 키(paik / mega / compose).
  final String id;
  final String name;

  /// 로고 이미지가 없을 때 로고 자리에 적는 한두 글자(실제 로고가 아니다).
  final String mark;

  /// 첫 화면 간판 아래 한 줄.
  final String tagline;

  /// 흰 바탕 위의 글씨·테두리·작은 채움에 쓰는 진한 색. 흰 글씨가 잘 보여야 한다.
  final Color color;

  /// 간판(맨 위 줄)과 큰 버튼의 바탕색. 노랑처럼 밝은 색도 된다.
  final Color brandColor;

  /// [brandColor] 위에 올리는 글씨 색.
  final Color onBrand;

  // 파란 간판 + 노란 글씨
  static const paik = CafeBrand(
    id: 'paik',
    name: '빽다방',
    mark: '빽',
    tagline: '원조커피와 빽스치노',
    color: Color(0xFF17358A),
    brandColor: Color(0xFF17358A),
    onBrand: Color(0xFFFFE04A),
  );

  // 노란 간판 + 짙은 갈색 글씨
  static const mega = CafeBrand(
    id: 'mega',
    name: '메가MGC커피',
    mark: 'M',
    tagline: '크게 마시는 메가리카노',
    color: Color(0xFF3A2413),
    brandColor: Color(0xFFFDD000),
    onBrand: Color(0xFF3A2413),
  );

  // 검은 간판 + 노란 글씨
  static const compose = CafeBrand(
    id: 'compose',
    name: '컴포즈커피',
    mark: 'C',
    tagline: '갓 내린 커피 한 잔',
    color: Color(0xFF1C1C1C),
    brandColor: Color(0xFF1C1C1C),
    onBrand: Color(0xFFFFDD00),
  );

  static const List<CafeBrand> all = [paik, mega, compose];

  /// 서버가 준 키로 찾는다. 모르는 키면 null.
  static CafeBrand? byId(String? id) {
    for (final b in all) {
      if (b.id == id) return b;
    }
    return null;
  }
}

/// 분류(커피·차…) 버튼이 놓이는 자리.
enum CategoryNav { top, side }

/// 메뉴를 보여 주는 방식.
enum MenuDisplay { grid, list }

/// 카페 키오스크 화면 구성 한 벌.
///
/// 실제 매장마다 키오스크 생김새가 다르므로, 연습을 시작할 때마다
/// [CafeKioskLayout.next]로 새 구성을 뽑아 주문이 끝날 때까지 그대로 쓴다.
/// 카페(이름·색·메뉴)는 고른 대로이고, 바뀌는 것은 분류 위치(위/왼쪽), 메뉴 모양(격자/목록),
/// 매장·포장 버튼 순서다.
/// 글씨 크기와 버튼 크기는 바꾸지 않는다(고령층 가독성 유지).
class CafeKioskLayout {
  const CafeKioskLayout({
    required this.brand,
    required this.categoryNav,
    required this.menuStyle,
    required this.takeOutFirst,
  });

  /// 어느 카페인지.
  final CafeBrand brand;
  final CategoryNav categoryNav;
  final MenuDisplay menuStyle;

  /// true면 첫 화면에서 '포장'이 '매장'보다 위에 나온다.
  final bool takeOutFirst;

  Color get color => brand.color;
  Color get brandColor => brand.brandColor;
  Color get onBrand => brand.onBrand;

  /// 화면 맨 위에 보이는 매장 이름.
  String get storeName => brand.name;

  /// 기본 구성.
  static const CafeKioskLayout standard = CafeKioskLayout(
    brand: CafeBrand.mega,
    categoryNav: CategoryNav.top,
    menuStyle: MenuDisplay.grid,
    takeOutFirst: false,
  );

  static final Random _random = Random();
  static CafeKioskLayout? _last;

  /// [brand] 카페의 새 구성을 뽑는다. 바로 전 연습과는 화면 배치가 다르게 나온다.
  static CafeKioskLayout next(CafeBrand brand) {
    final last = _last;
    while (true) {
      final layout = CafeKioskLayout(
        brand: brand,
        categoryNav:
            CategoryNav.values[_random.nextInt(CategoryNav.values.length)],
        menuStyle:
            MenuDisplay.values[_random.nextInt(MenuDisplay.values.length)],
        takeOutFirst: _random.nextBool(),
      );
      final sameArrangement =
          last != null &&
          layout.categoryNav == last.categoryNav &&
          layout.menuStyle == last.menuStyle;
      if (sameArrangement) continue;
      return _last = layout;
    }
  }

  /// 첫 화면의 매장/포장 버튼 순서.
  List<DiningOption> get diningOptions => takeOutFirst
      ? const [DiningOption.takeOut, DiningOption.dineIn]
      : const [DiningOption.dineIn, DiningOption.takeOut];

  /// 앱 기본 테마에 이 매장 색을 입힌 테마.
  ThemeData themed(ThemeData base) {
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(primary: color),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: brandColor,
        foregroundColor: onBrand,
        titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
          color: onBrand,
        ),
      ),
      progressIndicatorTheme: base.progressIndicatorTheme.copyWith(
        color: color,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: base.elevatedButtonTheme.style?.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? null : brandColor,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? null : onBrand,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style?.copyWith(
          foregroundColor: WidgetStatePropertyAll(color),
          side: WidgetStatePropertyAll(BorderSide(color: color, width: 2)),
        ),
      ),
    );
  }
}

/// 카페 화면을 이 구성의 색으로 감싼다.
class CafeKioskTheme extends StatelessWidget {
  const CafeKioskTheme({super.key, required this.layout, required this.child});

  final CafeKioskLayout layout;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Theme(data: layout.themed(Theme.of(context)), child: child);
}
