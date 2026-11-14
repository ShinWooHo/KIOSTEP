import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/widgets/number_pad.dart';

const phone = Size(1080, 2400); // 약 415x923dp
const tablet = Size(2560, 1600); // 가로 태블릿, 약 1280x800dp

Future<void> openApp(WidgetTester tester, Size size) async {
  voice = FakeVoiceService(); // 테스트에서는 실제 음성 기능 대신 가짜 사용
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(KioStepApp(settings: AppSettings()));
}

Future<void> tap(WidgetTester tester, String text) async {
  final f = find.text(text).first;
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> toMode(WidgetTester tester, String category) async {
  await tap(tester, '시작하기');
  await tap(tester, '로그인 없이 둘러보기');
  await tap(tester, category);
  await tap(tester, '연습하기');
}

void main() {
  testWidgets('기차: 출발역 → 도착역 → 날짜·인원 → 열차 선택', (tester) async {
    await openApp(tester, phone);
    await toMode(tester, '기차');
    expect(find.text('어디에서 출발하시나요?'), findsOneWidget);

    await tap(tester, '서울');
    await tap(tester, '서울에서 출발 · 다음');
    await tap(tester, '부산');
    await tap(tester, '부산까지 · 다음');
    expect(find.text('언제, 몇 분이 가시나요?'), findsOneWidget);

    await tap(tester, '총 1명 · 열차 조회');
    expect(find.text('매진'), findsOneWidget);
    await tap(tester, '06:00 → 08:40');
    expect(find.text('선택한 열차'), findsOneWidget);
  });

  testWidgets('카페: 포장 → 메뉴·옵션 → 주문 확인 → 결제', (tester) async {
    await openApp(tester, phone);
    await toMode(tester, '카페');
    await tap(tester, '포장해 갈게요');
    expect(find.text('메뉴를 골라 주세요'), findsOneWidget);

    await tap(tester, '아메리카노');
    expect(find.text('따뜻하게/차갑게를 골라 주세요'), findsOneWidget);
    await tap(tester, '🧊 차갑게');
    await tap(tester, '3,000원 담기');
    expect(find.text('1개 · 3,000원 주문하기'), findsOneWidget);

    await tap(tester, '1개 · 3,000원 주문하기');
    expect(find.text('차갑게 · 보통'), findsOneWidget);
    await tap(tester, '결제하기');
    await tap(tester, '카드 결제');
    expect(find.text('주문 완료!'), findsOneWidget);
  });

  testWidgets('미션하기: 미션 선택 → 시작하면 연습 화면에 미션 배너', (tester) async {
    await openApp(tester, phone);
    await tap(tester, '시작하기');
    await tap(tester, '로그인 없이 둘러보기');
    expect(find.text('광고'), findsOneWidget); // 업종 선택 화면의 임시 광고
    await tap(tester, '카페');
    await tap(tester, '미션하기');
    expect(find.text('도전할 미션을 골라 주세요.'), findsOneWidget);

    await tap(tester, '아메리카노 한 잔');
    await tap(tester, '미션 시작');
    expect(find.text('드시고 가세요, 가져가세요?'), findsOneWidget);
    expect(find.textContaining('미션: 따뜻한 아메리카노'), findsOneWidget);

    await tap(tester, '힌트');
    expect(find.textContaining('매장에서 먹어요"를 고르세요'), findsOneWidget);
  });

  for (final (name, size) in [('폰', phone), ('태블릿', tablet)]) {
    testWidgets('병원($name): 접수 → 본인 확인 → 진료과 → 번호표', (tester) async {
      await openApp(tester, size);
      await toMode(tester, '병원');
      expect(find.text('어떤 일로 오셨나요?'), findsOneWidget);

      await tap(tester, '진료 접수');
      Future<void> press(String digits) async {
        for (final d in digits.split('')) {
          final key = find.descendant(
              of: find.byType(NumberPad), matching: find.text(d));
          await tester.ensureVisible(key);
          await tester.tap(key);
          await tester.pumpAndSettle();
        }
      }

      await press('550312');
      expect(find.text('휴대폰 번호 뒤 4자리를 눌러 주세요.'), findsOneWidget);
      await press('1234');
      await tap(tester, '확인');

      await tap(tester, '안과');
      await tap(tester, '안과 접수하기');
      expect(find.text('접수가 끝났어요.'), findsOneWidget);
      expect(tester.takeException(), isNull); // 화면 넘침 등 오류 없음
    });
  }
}
