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
/// 바뀌는 것: 매장 색, 분류 위치(위/왼쪽), 메뉴 모양(격자/목록), 매장·포장 버튼 순서.
/// 글씨 크기와 버튼 크기는 바꾸지 않는다(고령층 가독성 유지).
class CafeKioskLayout {
  const CafeKioskLayout({
    required this.color,
    required this.categoryNav,
    required this.menuStyle,
    required this.takeOutFirst,
  });

  /// 매장 대표색. 흰 글씨가 잘 보이는 진한 색만 쓴다.
  final Color color;
  final CategoryNav categoryNav;
  final MenuDisplay menuStyle;

  /// true면 첫 화면에서 '포장'이 '매장'보다 위에 나온다.
  final bool takeOutFirst;

  /// 기본 구성(앱 원래 모습).
  static const CafeKioskLayout standard = CafeKioskLayout(
    color: Color(0xFF1B4F9C),
    categoryNav: CategoryNav.top,
    menuStyle: MenuDisplay.grid,
    takeOutFirst: false,
  );

  static const List<Color> _colors = [
    Color(0xFF1B4F9C), // 파랑
    Color(0xFF1E6B45), // 초록
    Color(0xFF6B3F23), // 갈색
    Color(0xFF9C2B2B), // 빨강
    Color(0xFF5B3A8C), // 보라
  ];

  static final Random _random = Random();
  static CafeKioskLayout? _last;

  /// 새 구성을 뽑는다. 바로 전 연습과는 색도, 화면 배치도 다르게 나온다.
  static CafeKioskLayout next() {
    final last = _last;
    while (true) {
      final layout = CafeKioskLayout(
        color: _colors[_random.nextInt(_colors.length)],
        categoryNav:
            CategoryNav.values[_random.nextInt(CategoryNav.values.length)],
        menuStyle: MenuDisplay.values[_random.nextInt(MenuDisplay.values.length)],
        takeOutFirst: _random.nextBool(),
      );
      final sameColor = last != null && layout.color == last.color;
      final sameArrangement = last != null &&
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
      appBarTheme: base.appBarTheme.copyWith(backgroundColor: color),
      progressIndicatorTheme:
          base.progressIndicatorTheme.copyWith(color: color),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: base.elevatedButtonTheme.style?.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.disabled) ? null : color),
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
