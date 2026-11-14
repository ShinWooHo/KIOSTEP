import '../cafe_models.dart';

/// 서버 없이 카페 화면을 그리기 위한 가짜 메뉴.
class MockCafeData {
  MockCafeData._();

  static const categories = [
    MenuCategory(id: 'coffee', name: '커피'),
    MenuCategory(id: 'tea', name: '차'),
    MenuCategory(id: 'drink', name: '음료'),
    MenuCategory(id: 'dessert', name: '디저트'),
  ];

  static const items = [
    MenuItem(id: 'americano', categoryId: 'coffee', name: '아메리카노', price: 3000, emoji: '☕', isPopular: true),
    MenuItem(id: 'latte', categoryId: 'coffee', name: '카페라떼', price: 3800, emoji: '🥛', isPopular: true),
    MenuItem(id: 'vanilla', categoryId: 'coffee', name: '바닐라라떼', price: 4300, emoji: '🍦'),
    MenuItem(id: 'mocha', categoryId: 'coffee', name: '카페모카', price: 4500, emoji: '🍫'),
    MenuItem(id: 'decaf', categoryId: 'coffee', name: '디카페인 아메리카노', price: 3500, emoji: '🌙'),
    MenuItem(id: 'green', categoryId: 'tea', name: '녹차', price: 3500, emoji: '🍵'),
    MenuItem(id: 'citron', categoryId: 'tea', name: '유자차', price: 4000, emoji: '🍋', isPopular: true),
    MenuItem(id: 'jujube', categoryId: 'tea', name: '대추차', price: 4500, emoji: '🫖'),
    MenuItem(id: 'ginger', categoryId: 'tea', name: '생강차', price: 4500, emoji: '🫚', soldOut: true),
    MenuItem(id: 'choco', categoryId: 'drink', name: '초코라떼', price: 4000, emoji: '🍫'),
    MenuItem(id: 'strawberry', categoryId: 'drink', name: '딸기라떼', price: 4800, emoji: '🍓'),
    MenuItem(id: 'ade', categoryId: 'drink', name: '레몬에이드', price: 4500, emoji: '🍋', hasTemperature: false),
    MenuItem(id: 'cake', categoryId: 'dessert', name: '치즈케이크', price: 5500, emoji: '🍰', hasTemperature: false),
    MenuItem(id: 'bread', categoryId: 'dessert', name: '소금빵', price: 3200, emoji: '🥐', hasTemperature: false),
    MenuItem(id: 'cookie', categoryId: 'dessert', name: '쿠키', price: 2500, emoji: '🍪', hasTemperature: false),
  ];
}
