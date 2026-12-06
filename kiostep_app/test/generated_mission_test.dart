import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/cafe_models.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/mock/mock_cafe_data.dart';
import 'package:kiostep_app/data/models.dart';

/// F-MS03 서버(AI)가 만든 미션을 앱이 읽고 채점할 수 있는지.
void main() {
  // 서버 응답 모양 그대로.
  final json = <String, dynamic>{
    'id': 'ai-cafe-179535416572',
    'businessType': 'cafe',
    'brand': 'mega',
    'brandName': '메가MGC커피',
    'title': '손주와 나들이',
    'situation': '손주와 공원에 다녀오는 길이에요.',
    'goal': '차가운 카페라떼 2잔과 메가초코 마카롱 1개를 포장해 가세요.',
    'level': 'hard',
    'timeLimitSec': 240,
    'hints': ['처음에 "포장해 갈게요"를 고르세요.'],
    'dining': 'TAKE_OUT',
    'lines': [
      {
        'menuItemId': 'mega-latte',
        'menuName': '카페라떼',
        'quantity': 2,
        'temperature': 'iced',
        'text': '차가운 카페라떼 2잔',
      },
      {
        'menuItemId': 'mega-macaron',
        'menuName': '메가초코 마카롱',
        'quantity': 1,
        'temperature': null,
        'text': '메가초코 마카롱 1개',
      },
    ],
    'aiWritten': true,
    'credit': 100,
  };

  MenuItem menu(String id) => MockCafeData.items.firstWhere((m) => m.id == id);

  test('서버가 만든 미션을 읽으면 정답까지 담긴다', () {
    final m = generatedCafeMissionFromJson(json);
    expect(m.id, startsWith(generatedMissionIdPrefix));
    expect(m.type, BusinessType.cafe);
    expect(m.story, '손주와 공원에 다녀오는 길이에요.');
    expect(m.steps, ['차가운 카페라떼 2잔', '메가초코 마카롱 1개', '포장해 가세요']);
    expect(m.cafeBrand, 'mega'); // 어느 카페에서 하는 미션인지
    expect(m.credit, 100); // 해내면 받는 크레딧
    expect(m.goal, isNot(contains('손주'))); // 배너에는 주문 문장만
    expect(m.level, MissionLevel.hard);
    expect(m.timeLimitSec, 240);
    expect(m.hints, hasLength(1));
    expect(m.cafeGoal!.dining, DiningOption.takeOut);
    expect(m.cafeGoal!.lines, hasLength(2));
  });

  test('만든 미션대로 주문하면 성공, 온도나 매장/포장이 다르면 실패', () {
    final m = generatedCafeMissionFromJson(json);

    final right = CafeOrder()
      ..dining = DiningOption.takeOut
      ..cart.addAll([
        CartItem(
          item: menu('mega-latte'),
          temperature: Temperature.iced,
          quantity: 2,
        ),
        CartItem(item: menu('mega-macaron')),
      ]);
    expect(gradeCafeMission(m, right, 30)!.success, isTrue);

    final wrong = CafeOrder()
      ..dining = DiningOption.dineIn
      ..cart.addAll([
        CartItem(
          item: menu('mega-latte'),
          temperature: Temperature.hot, // 따뜻하게 담음
          quantity: 2,
        ),
        CartItem(item: menu('mega-macaron')),
      ]);
    final grade = gradeCafeMission(m, wrong, 30)!;
    expect(grade.success, isFalse);
    expect(grade.reasons, hasLength(greaterThanOrEqualTo(2)));
  });
}
