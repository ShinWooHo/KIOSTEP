import 'dart:math';

import 'cafe_kiosk_layout.dart' show CategoryNav, MenuDisplay;

export 'cafe_kiosk_layout.dart' show CategoryNav, MenuDisplay;

/// 패스트푸드 키오스크 화면 구성 한 벌.
///
/// 실제 매장마다 키오스크 생김새가 다르므로, 연습이나 미션을 시작할 때마다
/// [FastfoodKioskLayout.next]로 새 구성을 뽑아 주문이 끝날 때까지 그대로 쓴다.
/// 가게(이름·색·메뉴)는 고른 대로이고, 바뀌는 것은 분류(버거·사이드·음료) 자리(위/왼쪽),
/// 메뉴 모양(목록/사진 카드), 매장·포장 버튼 순서다.
/// 글씨 크기와 버튼 크기는 바꾸지 않는다(고령층 가독성 유지).
class FastfoodKioskLayout {
  const FastfoodKioskLayout({
    required this.categoryNav,
    required this.menuStyle,
    required this.takeOutFirst,
  });

  final CategoryNav categoryNav;
  final MenuDisplay menuStyle;

  /// true면 식사 방법 화면에서 '포장'이 '매장에서 식사'보다 앞에 나온다.
  final bool takeOutFirst;

  /// 기본 구성(지금까지의 모습).
  static const FastfoodKioskLayout standard = FastfoodKioskLayout(
    categoryNav: CategoryNav.top,
    menuStyle: MenuDisplay.list,
    takeOutFirst: false,
  );

  /// 나올 수 있는 구성 전부(시험용).
  static List<FastfoodKioskLayout> get all => [
    for (final n in CategoryNav.values)
      for (final m in MenuDisplay.values)
        for (final t in [false, true])
          FastfoodKioskLayout(categoryNav: n, menuStyle: m, takeOutFirst: t),
  ];

  static final Random _random = Random();
  static FastfoodKioskLayout? _last;

  /// 시험에서 구성을 고정할 때 쓴다. null이면 매번 새로 뽑는다.
  static FastfoodKioskLayout? pinned;

  /// 새 구성을 뽑는다. 바로 전 연습과는 화면 배치가 다르게 나온다.
  static FastfoodKioskLayout next() {
    final fixed = pinned;
    if (fixed != null) return fixed;
    final last = _last;
    while (true) {
      final layout = FastfoodKioskLayout(
        categoryNav:
            CategoryNav.values[_random.nextInt(CategoryNav.values.length)],
        menuStyle:
            MenuDisplay.values[_random.nextInt(MenuDisplay.values.length)],
        takeOutFirst: _random.nextBool(),
      );
      if (last != null && layout.sameArrangement(last)) continue;
      return _last = layout;
    }
  }

  /// 화면 배치(분류 자리, 메뉴 모양)가 같은지. 매장·포장 순서는 보지 않는다.
  bool sameArrangement(FastfoodKioskLayout other) =>
      categoryNav == other.categoryNav && menuStyle == other.menuStyle;

  @override
  String toString() =>
      '${categoryNav.name}/${menuStyle.name}/${takeOutFirst ? 'takeOutFirst' : 'dineInFirst'}';
}
