// 카페 키오스크 화면용 모델. 서버 연동 시 fromJson만 추가하면 됩니다.

import 'cafe_kiosk_layout.dart';

enum DiningOption {
  dineIn('매장에서 먹어요', '🍽️'),
  takeOut('포장해 갈게요', '🛍️');

  const DiningOption(this.label, this.emoji);
  final String label;
  final String emoji;
}

class MenuCategory {
  const MenuCategory({required this.id, required this.name});
  final String id;
  final String name;

  // 서버 응답(F-C01)과 연동
  factory MenuCategory.fromJson(Map<String, dynamic> json) =>
      MenuCategory(id: json['id'] as String, name: json['name'] as String);
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    required this.emoji,
    this.hasTemperature = true,
    this.isPopular = false,
    this.soldOut = false,
  });

  final String id;
  final String categoryId;
  final String name;
  final int price;
  final String emoji; // 이미지 대신 임시 아이콘
  final bool hasTemperature; // 뜨거운/차가운 선택 여부
  final bool isPopular;
  final bool soldOut;

  /// 크기(보통/크게)를 고르는 메뉴인지. 디저트는 크기가 없다.
  bool get hasSize => categoryId != 'dessert';

  // 서버 응답(F-C02)과 연동
  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
    id: json['id'] as String,
    categoryId: json['categoryId'] as String,
    name: json['name'] as String,
    price: json['price'] as int,
    emoji: json['emoji'] as String? ?? '🥤',
    hasTemperature: json['hasTemperature'] as bool? ?? true,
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

  int get unitPrice => item.price + size.extraPrice;
  int get total => unitPrice * quantity;

  /// 고른 옵션. 온도도 크기도 없는 메뉴(디저트)는 빈 글이다.
  String get optionText => [
    if (temperature != null) temperature!.label,
    if (item.hasSize) size.label,
  ].join(' · ');
}

class CafeOrder {
  CafeOrder({this.layout = CafeKioskLayout.standard});

  /// 이번 연습에 쓰는 키오스크 화면 구성. 주문이 끝날 때까지 바뀌지 않는다.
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
          'size': c.size.code,
          'quantity': c.quantity,
        },
    ],
  };
}
