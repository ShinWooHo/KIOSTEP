// 카페 키오스크 화면용 모델.

import 'cafe_kiosk_layout.dart';

enum DiningOption {
  dineIn('매장에서 먹어요', '🍽️'),
  takeOut('포장해 갈게요', '🛍️');

  const DiningOption(this.label, this.emoji);
  final String label;
  final String emoji;
}

class MenuCategory {
  const MenuCategory({
    required this.id,
    required this.brandId,
    required this.name,
  });

  final String id;

  /// 어느 카페의 분류인지(paik / mega / compose).
  final String brandId;
  final String name;

  // 서버 응답(F-C01)과 연동
  factory MenuCategory.fromJson(Map<String, dynamic> json) => MenuCategory(
    id: json['id'] as String,
    brandId: json['brandId'] as String,
    name: json['name'] as String,
  );
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.brandId,
    required this.categoryId,
    required this.name,
    required this.price,
    this.icedExtra = 0,
    required this.emoji,
    this.art,
    this.hasTemperature = true,
    this.food = false,
    this.isPopular = false,
    this.soldOut = false,
  });

  final String id;

  /// 어느 카페의 메뉴인지(paik / mega / compose).
  final String brandId;
  final String categoryId;
  final String name;

  /// 기본 값. 온도를 고르는 메뉴는 따뜻한 것의 값이다.
  final int price;

  /// 차갑게 고르면 더 붙는 값(예: 아메리카노 +300원). 값이 같으면 0.
  final int icedExtra;
  final String emoji; // 그림이 없는 메뉴에 쓰는 아이콘

  /// 앱이 그려 둔 그림 가운데 어느 것을 쓸지(americano, latte, cake ...). 없으면 이모지를 쓴다.
  final String? art;
  final bool hasTemperature; // 뜨거운/차가운 선택 여부

  /// 먹을거리인지(빵·케이크 등).
  final bool food;
  final bool isPopular;
  final bool soldOut;

  /// 크기(보통/크게)를 고르는 메뉴인지.
  /// 세 카페 모두 크기는 고르지 않는다(큰 컵은 '메가리카노'처럼 따로 있는 메뉴다).
  bool get hasSize => false;

  /// [temperature]로 골랐을 때의 한 개 값.
  int priceFor(Temperature? temperature) =>
      price + (temperature == Temperature.iced ? icedExtra : 0);

  // 서버 응답(F-C02)과 연동
  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
    id: json['id'] as String,
    brandId: json['brandId'] as String,
    categoryId: json['categoryId'] as String,
    name: json['name'] as String,
    price: json['price'] as int,
    icedExtra: json['icedExtra'] as int? ?? 0,
    emoji: json['emoji'] as String? ?? '🥤',
    art: json['art'] as String?,
    hasTemperature: json['hasTemperature'] as bool? ?? true,
    food: json['food'] as bool? ?? false,
    isPopular: json['isPopular'] as bool? ?? false,
    soldOut: json['soldOut'] as bool? ?? false,
  );
}

enum Temperature {
  hot('따뜻하게', 'hot'),
  iced('차갑게', 'iced');

  const Temperature(this.label, this.code);
  final String label;
  final String code; // 서버 전송용
}

enum CupSize {
  regular('보통', 0, 'regular'),
  large('크게', 500, 'large');

  const CupSize(this.label, this.extraPrice, this.code);
  final String label;
  final int extraPrice;
  final String code; // 서버 전송용
}

class CartItem {
  CartItem({
    required this.item,
    this.temperature,
    this.size = CupSize.regular,
    this.quantity = 1,
  });

  final MenuItem item;
  Temperature? temperature;
  CupSize size;
  int quantity;

  int get unitPrice =>
      item.priceFor(temperature) + (item.hasSize ? size.extraPrice : 0);
  int get total => unitPrice * quantity;

  /// 고른 옵션. 온도도 크기도 없는 메뉴는 빈 글이다.
  String get optionText => [
    if (temperature != null) temperature!.label,
    if (item.hasSize) size.label,
  ].join(' · ');
}

class CafeOrder {
  CafeOrder({this.layout = CafeKioskLayout.standard});

  /// 이번 연습에 쓰는 키오스크 화면 구성(어느 카페인지도 여기 있다). 주문이 끝날 때까지 바뀌지 않는다.
  final CafeKioskLayout layout;

  DiningOption? dining;
  final List<CartItem> cart = [];

  int get totalCount => cart.fold(0, (s, c) => s + c.quantity);
  int get totalPrice => cart.fold(0, (s, c) => s + c.total);

  // 서버 주문 생성(F-C03) 요청 본문
  /// [memberId]는 로그인한 회원 번호. 로그인 없이 둘러보는 중이면 null.
  Map<String, dynamic> toRequestJson({int? memberId}) => {
    'memberId': memberId,
    'dining': (dining ?? DiningOption.dineIn) == DiningOption.dineIn
        ? 'DINE_IN'
        : 'TAKE_OUT',
    'lines': [
      for (final c in cart)
        {
          'menuItemId': c.item.id,
          'temperature': c.temperature?.code,
          'quantity': c.quantity,
        },
    ],
  };
}
