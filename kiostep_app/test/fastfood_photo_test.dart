import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/screens/fastfood/fastfood_photo.dart';
import 'package:material_ui/material_ui.dart';

/// 패스트푸드 메뉴 사진 자리: 가게별 사진 이름, 사진이 없을 때 이모지.
void main() {
  test('같은 이름의 메뉴도 가게마다 사진 파일이 다르다', () {
    final mcBulgogi = FastfoodBrand.mcdonalds.burger('bulgogi')!;
    final lotteBulgogi = FastfoodBrand.lotteria.burger('bulgogi')!;
    expect(
      FoodPhoto.path(FastfoodBrand.mcdonalds, mcBulgogi),
      'assets/fastfood/mcdonalds-bulgogi.png',
    );
    expect(
      FoodPhoto.path(FastfoodBrand.lotteria, lotteBulgogi),
      'assets/fastfood/lotteria-bulgogi.png',
    );
    expect(
      FoodPhoto.path(FastfoodBrand.burgerking, fastfoodSides.first),
      'assets/fastfood/burgerking-fries.png',
    );
  });

  testWidgets('사진이 없으면 이모지를 보여 준다', (tester) async {
    final whopper = FastfoodBrand.burgerking.burger('whopper')!;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: FoodPhoto(brand: FastfoodBrand.burgerking, item: whopper),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(whopper.emoji), findsOneWidget);
    expect(tester.getSize(find.byType(FoodPhoto)), const Size(76, 76));
    expect(tester.takeException(), isNull);
  });
}