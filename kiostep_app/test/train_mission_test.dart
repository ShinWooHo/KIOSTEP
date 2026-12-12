import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/mission_tracker.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/train/train_kiosk.dart' show dateText;
import 'package:material_ui/material_ui.dart' show Draggable;

/// 기차 미션: 승차권이 나올 때 채점하고, 틀린 단계는 실수로 센다.
void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  test('채점에서 틀린 단계는 그 단계의 실수로 더한다', () {
    final t = MissionTracker()..start();
    t.enter(Object(), '인원');
    final steps = t.finish(wrongSteps: ['인원', '날짜']);
    expect({for (final s in steps) s.name: s.mistakes}, {'인원': 1, '날짜': 1});
  });

  /// 첫 화면에서 train1 미션(내일 대전, 어른 1명, 낮 12시 전, 카드 결제)을 시작해
  /// 결제 수단을 고르는 화면까지 간다.
  Future<void> buyUpToPay(WidgetTester tester) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(endMission);
    await tester.pumpWidget(KioStepApp(settings: AppSettings()));

    await tap(tester, '시작하기');
    await tap(tester, '로그인 없이 둘러보기');
    await tap(tester, '기차');
    await tap(tester, '미션하기');
    await tap(tester, '서울에서 대전까지');
    await tap(tester, '시작하기');
    expect(currentMission.value?.id, 'train1');

    await tap(tester, '승차권 사기');
    await tap(tester, '대전');
    await tap(tester, '대전역으로 · 확인');

    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    await tap(tester, '내일');
    await tap(tester, '${dateText(tomorrow)} · 확인');
    await tap(tester, '빠른 열차');
    await tap(tester, '빠른 열차 · 확인');
    await tap(tester, '모두 1명 · 확인');
    await tap(tester, '일반실');
    await tap(tester, 'KTX 101 · 일반실 · 확인');

    // 결제 수단은 카드·휴대폰·쿠폰 세 가지다(현금은 없다).
    expect(find.text('카드 결제'), findsOneWidget);
    expect(find.text('휴대폰 결제'), findsOneWidget);
    expect(find.text('쿠폰 사용'), findsOneWidget);
    expect(find.text('현금'), findsNothing);
  }

  /// 결제기 앞 화면에서 그림을 끌어 [slot] 칸에 놓는다.
  Future<void> dragTo(WidgetTester tester, String slot) async {
    final from = tester.getCenter(find.byType(Draggable<String>));
    final to = tester.getCenter(find.text(slot));
    await tester.timedDragFrom(from, to - from, const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  }

  testWidgets('미션대로 표를 사면 승차권 화면에 미션 성공이 나온다', (tester) async {
    await buyUpToPay(tester);
    await tap(tester, '카드 결제');
    await dragTo(tester, '카드 넣는 곳');
    await tap(tester, '카드 뺐어요 · 승차권 받기');

    expect(find.text('미션 성공!'), findsOneWidget);
    expect(find.text('미션대로 표를 샀어요.'), findsOneWidget);
    expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    expect(find.text('승차권과 카드를 꼭 챙기세요.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('휴대폰 결제: 휴대폰을 대면 결제가 끝나고, 미션과 다른 결제 수단이라 실패로 알려 준다', (tester) async {
    await buyUpToPay(tester);
    await tap(tester, '휴대폰 결제');
    expect(find.text('휴대폰을 대 주세요'), findsOneWidget);
    await dragTo(tester, '휴대폰 대는 곳');
    // 카드와 달리 뺄 것이 없다. 바로 승차권을 받는다.
    expect(find.text('결제가 끝났어요'), findsOneWidget);
    await tap(tester, '승차권 받기');

    expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    expect(find.text('승차권을 꼭 챙기세요.'), findsOneWidget);
    expect(find.text('미션 성공!'), findsNothing);
    expect(find.textContaining('결제는 카드로 해야 해요. (고른 것: 휴대폰 결제)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('쿠폰 사용: 끌지 않고 아래 단추로 바코드를 비춰도 된다', (tester) async {
    await buyUpToPay(tester);
    await tap(tester, '쿠폰 사용');
    expect(find.text('쿠폰 바코드를 비춰 주세요'), findsOneWidget);
    expect(find.text('바코드 읽는 곳'), findsOneWidget);
    await tap(tester, '쿠폰 비추기 (연습)');
    expect(find.text('결제가 끝났어요'), findsOneWidget);
    await tap(tester, '승차권 받기');

    expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    expect(find.textContaining('결제는 카드로 해야 해요. (고른 것: 쿠폰 사용)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('서버가 보낸 미션에서 결제 수단을 읽는다', () {
    Map<String, dynamic> trainJson(String? pay) => {
      'id': 'ai-train-test-pay',
      'title': '내일 서울에서 대전 가는 표',
      'goal': '내일 서울에서 대전 가는 기차표를 어른 1명으로 사세요.',
      'level': 'easy',
      'train': {
        'arrival': '대전',
        'dayOffset': 1,
        'adults': 1,
        'children': 0,
        'seniors': 0,
        'texts': ['서울에서 대전 가는 표', '내일 출발', '어른 1명', '휴대폰으로 결제하기'],
        'departure': '서울',
        'pay': ?pay,
      },
    };
    final withPay = generatedTrainMissionFromJson(trainJson('phone'));
    expect(withPay.trainGoal!.pay, PayMethod.phone);
    expect(withPay.steps.last, '휴대폰으로 결제하기');
    // 결제 수단을 보내지 않는 예전 서버의 미션은 아무 수단으로 내도 된다.
    expect(generatedTrainMissionFromJson(trainJson(null)).trainGoal!.pay, isNull);

    Map<String, dynamic> fastfoodJson(String? pay) => {
      'id': 'ai-fastfood-test-pay',
      'title': '빅맥 단품 포장',
      'goal': '빅맥 단품 1개를 포장해 가세요.',
      'level': 'easy',
      'extra': {
        'spec': {
          'brand': 'mcdonalds',
          'dining': 'TAKE_OUT',
          'burger': 'bigmac',
          'set': false,
          'pay': ?pay,
        },
        'texts': ['빅맥 단품 1개', '포장해 가세요'],
      },
    };
    expect(
      generatedExtraMissionFromJson(BusinessType.fastfood, fastfoodJson('coupon')).fastfoodGoal!.pay,
      PayMethod.coupon,
    );
    expect(
      generatedExtraMissionFromJson(BusinessType.fastfood, fastfoodJson(null)).fastfoodGoal!.pay,
      isNull,
    );
  });
}
