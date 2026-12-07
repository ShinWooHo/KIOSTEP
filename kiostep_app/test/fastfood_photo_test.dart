import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/screens/fastfood/fastfood_photo.dart';
import 'package:material_ui/material_ui.dart';

/// 패스트푸드 메뉴 사진 자리: 가게별 사진 폴더, 사진이 없을 때 이모지.
void main() {
  test('같은 이름의 메뉴도 가게마다 사진 파일이 다르다', () {
    final mcBulgogi = FastfoodBrand.mcdonalds.burger('bulgogi')!;
    final lotteBulgogi = FastfoodBrand.lotteria.burger('bulgogi')!;
    expect(
      FoodPhoto.path(FastfoodBrand.mcdonalds, mcBulgogi),
      'assets/fastfood/mcdonalds/bulgogi.png',
    );
    expect(
      FoodPhoto.path(FastfoodBrand.lotteria, lotteBulgogi),
      'assets/fastfood/lotteria/bulgogi.png',
    );
    expect(
      FoodPhoto.path(FastfoodBrand.burgerking, fastfoodSides.first),
      'assets/fastfood/burgerking/fries.png',
    );
  });

  test('가게마다 버거 13개, 메뉴 20개이고 id가 겹치지 않는다', () {
    for (final b in FastfoodBrand.all) {
      expect(b.burgers.length, 13, reason: b.name);
      expect(
        b.burgers.length + fastfoodSides.length + fastfoodDrinks.length,
        20,
        reason: b.name,
      );
      final ids = [
        for (final x in [...b.burgers, ...fastfoodSides, ...fastfoodDrinks])
          x.id,
      ];
      expect(ids.toSet().length, ids.length, reason: b.name);
    }
  });

  testWidgets('사진이 없으면 이모지를 보여 준다', (tester) async {
    // 실제 메뉴는 사진이 계속 늘어나므로, 사진 파일이 절대 없는 가짜 메뉴로 확인한다.
    const noPhoto = FoodItem('no-photo-test-item', '사진 없는 메뉴', 0, '🍔');
    expect(
      FoodPhoto.path(FastfoodBrand.burgerking, noPhoto),
      'assets/fastfood/burgerking/no-photo-test-item.png',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: FoodPhoto(brand: FastfoodBrand.burgerking, item: noPhoto),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(noPhoto.emoji), findsOneWidget);
    expect(tester.getSize(find.byType(FoodPhoto)), const Size(76, 76));
    expect(tester.takeException(), isNull);
  });
}