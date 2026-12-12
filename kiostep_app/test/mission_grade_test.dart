import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/cafe_models.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mock/mock_cafe_data.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/data/models.dart';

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
        CartItem(item: menu('mega-americano'), temperature: Temperature.hot),
      ]),
      30,
      pay: PayMethod.card,
    )!;
    expect(grade.success, isTrue);
    expect(grade.elapsedSec, 30);
  });

  test('온도와 매장/포장이 다르면 실패하고 이유가 나온다', () {
    final grade = gradeCafeMission(
      mission('cafe1'),
      order(DiningOption.takeOut, [
        CartItem(item: menu('mega-americano'), temperature: Temperature.iced),
      ]),
      30,
      pay: PayMethod.card,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons, hasLength(2));
  });

  test('미션에 없는 메뉴를 더 담으면 실패', () {
    final grade = gradeCafeMission(
      mission('cafe1'),
      order(DiningOption.dineIn, [
        CartItem(item: menu('mega-americano'), temperature: Temperature.hot),
        CartItem(item: menu('mega-macaron')),
      ]),
      30,
      pay: PayMethod.card,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, contains('미션에 없는 메뉴'));
  });

  test('아무 메뉴나 담으면 없는 메뉴라고 알려 준다', () {
    final grade = gradeCafeMission(
      mission('cafe2'),
      order(DiningOption.takeOut, [
        CartItem(item: menu('mega-americano'), temperature: Temperature.hot),
      ]),
      30,
      pay: PayMethod.phone,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.last, contains('아메리카노'));
  });

  test('맞는 메뉴라도 옵션이 다른 것을 더 담으면 실패', () {
    final grade = gradeCafeMission(
      mission('cafe1'),
      order(DiningOption.dineIn, [
        CartItem(item: menu('mega-americano'), temperature: Temperature.hot),
        CartItem(item: menu('mega-americano'), temperature: Temperature.iced),
      ]),
      30,
      pay: PayMethod.card,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, contains('더 많이'));
  });

  test('같은 메뉴를 나눠 담아도 수량을 합쳐서 본다', () {
    final grade = gradeCafeMission(
      mission('cafe3'),
      order(DiningOption.takeOut, [
        CartItem(item: menu('paik-grapefruit')),
        CartItem(item: menu('paik-grapefruit')),
        CartItem(item: menu('paik-big-americano')),
        CartItem(item: menu('paik-salad-bread')),
      ]),
      100,
      pay: PayMethod.coupon,
    )!;
    expect(grade.success, isTrue);
  });

  test('제한 시간을 넘기면 주문이 맞아도 실패', () {
    final grade = gradeCafeMission(
      mission('cafe2'),
      order(DiningOption.takeOut, [
        CartItem(item: menu('compose-latte'), temperature: Temperature.iced),
        CartItem(item: menu('compose-strawberry')),
      ]),
      181,
      pay: PayMethod.phone,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, contains('제한 시간'));
  });

  test('결제 방법이 미션과 다르면 실패하고, 틀린 단계는 결제다', () {
    final right = order(DiningOption.dineIn, [
      CartItem(item: menu('mega-americano'), temperature: Temperature.hot),
    ]);
    final grade = gradeCafeMission(
      mission('cafe1'),
      right,
      30,
      pay: PayMethod.coupon,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, '결제는 카드로 해야 해요. (고른 것: 쿠폰 사용)');
    expect(grade.wrongSteps, ['결제']);
  });

  test('결제 방법을 정하지 않은 미션(예전 서버)은 아무 방법으로 내도 된다', () {
    const old = Mission(
      id: 'old',
      type: BusinessType.cafe,
      title: '예전 미션',
      goal: '따뜻한 아메리카노 1잔',
      level: MissionLevel.easy,
      cafeGoal: CafeMissionGoal(
        lines: [
          CafeMissionLine(
            'mega-americano',
            '아메리카노',
            1,
            temperature: Temperature.hot,
          ),
        ],
      ),
    );
    final right = order(DiningOption.dineIn, [
      CartItem(item: menu('mega-americano'), temperature: Temperature.hot),
    ]);
    expect(gradeCafeMission(old, right, 30)!.success, isTrue);
    expect(
      gradeCafeMission(old, right, 30, pay: PayMethod.phone)!.success,
      isTrue,
    );
  });

  test('채점 기준이 없는 미션은 채점하지 않는다', () {
    expect(gradeCafeMission(mission('train1'), CafeOrder(), 10), isNull);
  });
}
