// 카페 키오스크 화면용 모델. 서버 연동 시 fromJson만 추가하면 됩니다.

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
}

enum Temperature { hot('따뜻하게'), iced('차갑게');
  const Temperature(this.label);
  final String label;
}

enum CupSize {
  regular('보통', 0),
  large('크게', 500);

  const CupSize(this.label, this.extraPrice);
  final String label;
  final int extraPrice;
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

  String get optionText => [
        if (temperature != null) temperature!.label,
        size.label,
      ].join(' · ');
}

class CafeOrder {
  DiningOption? dining;
  final List<CartItem> cart = [];

  int get totalCount => cart.fold(0, (s, c) => s + c.quantity);
  int get totalPrice => cart.fold(0, (s, c) => s + c.total);
}
