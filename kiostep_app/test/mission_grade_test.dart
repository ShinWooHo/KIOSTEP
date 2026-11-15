import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/cafe_models.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mock/mock_cafe_data.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';

/// F-MS01 카페 미션 채점.
void main() {
  Mission mission(String id) => MockMissions.all.firstWhere((m) => m.id == id);
  MenuItem menu(String id) => MockCafeData.items.firstWhere((m) => m.id == id);

  CafeOrder order(DiningOption dining, List<CartItem> cart) =>
      CafeOrder()
        ..dining = dining
        ..cart.addAll(cart);

  test('미션대로 주문하면 성공', () {
    final grade = gradeCafeMission(
      mission('cafe1'),
      order(DiningOption.dineIn, [
        CartItem(item: menu('americano'), temperature: Temperature.hot),
      ]),
      30,
    )!;
    expect(grade.success, isTrue);
    expect(grade.elapsedSec, 30);
  });

  test('온도와 매장/포장이 다르면 실패하고 이유가 나온다', () {
    final grade = gradeCafeMission(
      mission('cafe1'),
      order(DiningOption.takeOut, [
        CartItem(item: menu('americano'), temperature: Temperature.iced),
      ]),
      30,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons, hasLength(2));
  });

  test('미션에 없는 메뉴를 더 담으면 실패', () {
    final grade = gradeCafeMission(
      mission('cafe1'),
      order(DiningOption.dineIn, [
        CartItem(item: menu('americano'), temperature: Temperature.hot),
        CartItem(item: menu('cookie')),
      ]),
      30,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, contains('미션에 없는 메뉴'));
  });

  test('아무 메뉴나 담으면 없는 메뉴라고 알려 준다', () {
    final grade = gradeCafeMission(
      mission('cafe2'),
      order(DiningOption.takeOut, [
        CartItem(item: menu('americano'), temperature: Temperature.hot),
      ]),
      30,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.last, contains('아메리카노'));
  });

  test('맞는 메뉴라도 옵션이 다른 것을 더 담으면 실패', () {
    final grade = gradeCafeMission(
      mission('cafe1'),
      order(DiningOption.dineIn, [
        CartItem(item: menu('americano'), temperature: Temperature.hot),
        CartItem(item: menu('americano'), temperature: Temperature.iced),
      ]),
      30,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, contains('더 많이'));
  });

  test('같은 메뉴를 나눠 담아도 수량을 합쳐서 본다', () {
    final grade = gradeCafeMission(
      mission('cafe3'),
      order(DiningOption.takeOut, [
        CartItem(item: menu('citron'), temperature: Temperature.hot),
        CartItem(item: menu('citron'), temperature: Temperature.iced),
        CartItem(
            item: menu('americano'),
            temperature: Temperature.hot,
            size: CupSize.large),
        CartItem(item: menu('cake')),
      ]),
      100,
    )!;
    expect(grade.success, isTrue);
  });

  test('제한 시간을 넘기면 주문이 맞아도 실패', () {
    final grade = gradeCafeMission(
      mission('cafe2'),
      order(DiningOption.takeOut, [
        CartItem(item: menu('latte'), temperature: Temperature.iced),
        CartItem(item: menu('strawberry'), temperature: Temperature.iced),
      ]),
      181,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, contains('제한 시간'));
  });

  test('채점 기준이 없는 미션은 채점하지 않는다', () {
    expect(gradeCafeMission(mission('train1'), CafeOrder(), 10), isNull);
  });
}
