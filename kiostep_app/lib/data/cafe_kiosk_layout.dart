import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'cafe_models.dart';

/// 분류(커피·차…) 버튼이 놓이는 자리.
enum CategoryNav { top, side }

/// 메뉴를 보여 주는 방식.
enum MenuDisplay { grid, list }

/// 카페 키오스크 화면 구성 한 벌.
///
/// 실제 매장마다 키오스크 생김새가 다르므로, 연습을 시작할 때마다
/// [CafeKioskLayout.next]로 새 구성을 뽑아 주문이 끝날 때까지 그대로 쓴다.
/// 바뀌는 것: 매장(색·이름), 분류 위치(위/왼쪽), 메뉴 모양(격자/목록), 매장·포장 버튼 순서.
/// 매장 색은 실제로 자주 보는 카페 키오스크의 색 느낌을 참고했다(이름·로고는 가상).
/// 글씨 크기와 버튼 크기는 바꾸지 않는다(고령층 가독성 유지).
class CafeKioskLayout {
  const CafeKioskLayout({
    required this.color,
    required this.storeName,
    Color? brandColor,
    this.onBrand = Colors.white,
    required this.categoryNav,
    required this.menuStyle,
    required this.takeOutFirst,
  }) : brandColor = brandColor ?? color;

  /// 흰 바탕 위의 글씨·테두리·작은 채움에 쓰는 진한 색. 흰 글씨가 잘 보여야 한다.
  final Color color;

  /// 간판(맨 위 줄)과 큰 버튼의 바탕색. 노랑처럼 밝은 색도 된다.
  final Color brandColor;

  /// [brandColor] 위에 올리는 글씨 색.
  final Color onBrand;

  /// 화면 맨 위에 보이는 매장 이름(가상의 매장).
  final String storeName;
  final CategoryNav categoryNav;
  final MenuDisplay menuStyle;

  /// true면 첫 화면에서 '포장'이 '매장'보다 위에 나온다.
  final bool takeOutFirst;

  /// 기본 구성(앱 원래 모습).
  static const CafeKioskLayout standard = CafeKioskLayout(
    color: Color(0xFF1B4F9C),
    storeName: '스텝 커피',
    categoryNav: CategoryNav.top,
    menuStyle: MenuDisplay.grid,
    takeOutFirst: false,
  );

  /// 매장 한 곳의 색 묶음: (글씨 색, 간판 색, 간판 글씨 색, 이름).
  /// 저가 커피 세 곳(메가커피·컴포즈커피·빽다방)의 색 조합을 참고했다.
  /// 이름과 로고는 모두 가상이다.
  static const List<(Color, Color, Color, String)> _stores = [
    // 노란 간판 + 짙은 갈색 글씨 (메가커피 색 느낌)
    (Color(0xFF3A2413), Color(0xFFFFD400), Color(0xFF3A2413), '옐로 커피'),
    // 검은 간판 + 노란 글씨 (컴포즈커피 색 느낌)
    (Color(0xFF1C1C1C), Color(0xFF1C1C1C), Color(0xFFFFDD00), '까망 커피'),
    // 파란 간판 + 노란 글씨 (빽다방 색 느낌)
    (Color(0xFF17358A), Color(0xFF17358A), Color(0xFFFFE04A), '파랑다방'),
  ];

  static final Random _random = Random();
  static CafeKioskLayout? _last;

  /// 새 구성을 뽑는다. 바로 전 연습과는 색도, 화면 배치도 다르게 나온다.
  static CafeKioskLayout next() {
    final last = _last;
    while (true) {
      final (color, brandColor, onBrand, storeName) =
          _stores[_random.nextInt(_stores.length)];
      final layout = CafeKioskLayout(
        color: color,
        brandColor: brandColor,
        onBrand: onBrand,
        storeName: storeName,
        categoryNav:
            CategoryNav.values[_random.nextInt(CategoryNav.values.length)],
        menuStyle:
            MenuDisplay.values[_random.nextInt(MenuDisplay.values.length)],
        takeOutFirst: _random.nextBool(),
      );
      final sameColor = last != null && layout.storeName == last.storeName;
      final sameArrangement =
          last != null &&
          layout.categoryNav == last.categoryNav &&
          layout.menuStyle == last.menuStyle;
      if (sameColor || sameArrangement) continue;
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
