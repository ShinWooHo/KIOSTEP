import 'dart:ui' show Size;

import 'package:flutter/foundation.dart' show ValueKey;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/tap_voice.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/train_kiosk_layout.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/common/home_screen.dart';
import 'package:kiostep_app/screens/train/train_kiosk.dart' show dateText;
import 'package:kiostep_app/widgets/number_pad.dart';
import 'package:material_ui/material_ui.dart'
    show Draggable, ElevatedButton, MaterialApp, Scrollable;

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
  testWidgets('기차: 승차권 사기 → 도착역 → 날짜 → 종류 → 인원 → 열차 → 카드 → 승차권', (
    tester,
  ) async {
    // 연습의 출발역은 들어올 때마다 바뀌므로 여기서는 서울로 고정한다.
    TrainPracticeStation.pinned = '서울';
    addTearDown(() => TrainPracticeStation.pinned = null);
    await openApp(tester, phone);
    await toMode(tester, '기차');
    expect(find.text('서울역'), findsOneWidget); // 지금 계신 곳(출발역)

    await tap(tester, '승차권 사기');
    await tap(tester, '부산');
    await tap(tester, '부산역으로 · 확인');

    // 오늘은 이미 떠난 열차가 숨겨지므로 내일로 고른다.
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    await tap(tester, '내일');
    await tap(tester, '${dateText(tomorrow)} · 확인');

    await tap(tester, '빠른 열차');
    await tap(tester, '빠른 열차 · 확인');
    await tap(tester, '모두 1명 · 확인');

    expect(find.text('매진'), findsWidgets);
    await tap(tester, '일반실');
    await tap(tester, 'KTX 101 · 일반실 · 확인');

    await tap(tester, '카드');
    // 카드를 끌어서 "카드 넣는 곳"에 놓는다.
    final card = tester.getCenter(find.byType(Draggable<String>));
    final slot = tester.getCenter(find.text('카드 넣는 곳'));
    await tester.timedDragFrom(
      card,
      slot - card,
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    expect(find.text('결제가 끝났어요'), findsOneWidget);
    await tap(tester, '카드 뺐어요 · 승차권 받기');

    expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    await tap(tester, '처음으로');
    expect(find.text('승차권이 나왔어요!'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('고른 것을 읽을 때 받침에 맞춰 을/를을 붙인다', () {
    expect(chosenSentence('부산'), '부산을 선택했어요');
    expect(chosenSentence('승차권 사기'), '승차권 사기를 선택했어요');
    expect(chosenSentence('경로 3명'), '경로 3명을 선택했어요');
    expect(chosenSentence('KTX'), 'KTX를 선택했어요');
  });

  testWidgets('카페: 포장 → 메뉴·옵션 → 주문 확인 → 결제', (tester) async {
    await openApp(tester, phone);
    await toMode(tester, '카페');
    await tap(tester, '메가MGC커피');
    await tap(tester, '포장해\n갈게요');
    expect(find.text('메뉴를 골라 주세요'), findsOneWidget);

    await tap(tester, '아메리카노');
    expect(find.text('따뜻하게/차갑게를 골라 주세요'), findsOneWidget);
    await tap(tester, '차갑게');
    await tap(tester, '2,000원 담기');
    expect(find.text('1개 · 2,000원 주문하기'), findsOneWidget);

    await tap(tester, '1개 · 2,000원 주문하기');
    expect(find.text('차갑게'), findsOneWidget);
    await tap(tester, '결제하기');
    expect(find.text('포인트를 적립하시겠어요?'), findsOneWidget);
    await tap(tester, '적립 안 함');
    await tap(tester, '카드 결제');

    // 결제기: 카드를 꽂고 → 결제 중 → 카드를 뽑아야 주문이 끝난다.
    final device = find.byKey(const ValueKey('pay-device'));
    expect(find.text('카드를 투입구에 끝까지 꽂아 주세요.'), findsOneWidget);
    await tester.tap(device);
    await tester.pumpAndSettle();
    expect(find.text('결제가 끝났어요. 카드를 뽑아 주세요.'), findsOneWidget);
    await tester.tap(device);
    await tester.pumpAndSettle();
    expect(find.text('주문 완료!'), findsOneWidget);
    expect(tester.takeException(), isNull); // 화면 넘침 등 오류 없음
  });

  // 휴대폰·쿠폰은 카드와 달리 꽂고 뽑지 않는다. 한 번 대면(비추면) 끝난다.
  for (final (method, ready, working) in [
    ('휴대폰 결제', '휴대폰에서 결제 앱을 켜고, 결제기의 표시에 휴대폰을 대 주세요.', '결제 중이에요. 잠시만 기다려 주세요.'),
    (
      '쿠폰 사용',
      '휴대폰에 쿠폰 바코드를 띄우고, 빨간 불빛이 나오는 스캐너에 비춰 주세요.',
      '쿠폰을 읽고 있어요. 잠시만 기다려 주세요.',
    ),
  ]) {
    testWidgets('카페: $method 은 한 번 대면 주문이 끝난다', (tester) async {
      await openApp(tester, phone);
      await toMode(tester, '카페');
      await tap(tester, '메가MGC커피');
      await tap(tester, '메가MGC커피');
      await tap(tester, '포장해\n갈게요');
      await tap(tester, '아메리카노');
      await tap(tester, '차갑게');
      await tap(tester, '2,000원 담기');
      await tap(tester, '1개 · 2,000원 주문하기');
      await tap(tester, '결제하기');
      await tap(tester, '적립 안 함');
      await tap(tester, method);

      expect(find.text(ready), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pay-device')));
      await tester.pump();
      expect(find.text(working), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('주문 완료!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('카페: 크기는 고르지 않고, 차가운 아메리카노는 값이 더 붙는다', (tester) async {
    await openApp(tester, phone);
    await toMode(tester, '카페');
    await tap(tester, '메가MGC커피');
    await tap(tester, '포장해\n갈게요');

    await tap(tester, '커피');
    await tap(tester, '아메리카노');
    expect(find.text('크기'), findsNothing);
    expect(find.text('+300원'), findsOneWidget); // 차갑게는 300원 더
    await tap(tester, '따뜻하게');
    expect(find.text('1,700원 담기'), findsOneWidget);
    await tap(tester, '차갑게');
    expect(find.text('2,000원 담기'), findsOneWidget);
    await tap(tester, '취소');

    // 먹을거리는 온도도 고르지 않는다.
    await tap(tester, '디저트');
    await tap(tester, '치즈 케익');
    expect(find.text('온도'), findsNothing);
    expect(find.text('수량'), findsOneWidget);
    await tap(tester, '3,500원 담기');
    expect(find.text('1개 · 3,500원 주문하기'), findsOneWidget);
  });

  testWidgets('카페: 세 카페 중 하나를 골라 그 카페의 메뉴로 연습한다 (F-C05)', (tester) async {
    await openApp(tester, phone);
    await toMode(tester, '카페');
    expect(find.text('어느 카페에서 주문해 볼까요?'), findsOneWidget);
    expect(find.text('빽다방'), findsOneWidget);
    expect(find.text('메가MGC커피'), findsOneWidget);
    expect(find.text('컴포즈커피'), findsOneWidget);

    await tap(tester, '빽다방');
    expect(find.text('드시고 가세요, 가져가세요?'), findsOneWidget);
    await tap(tester, '매장에서\n먹어요');
    // 빽다방에만 있는 메뉴가 보이고, 다른 카페 메뉴는 없다.
    expect(find.text('원조커피'), findsOneWidget);
    expect(find.text('메가리카노'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('미션하기: 미션 선택 → 시작하면 연습 화면에 미션 배너', (tester) async {
    await openApp(tester, phone);
    await tap(tester, '시작하기');
    await tap(tester, '로그인 없이 둘러보기');
    expect(find.text('오늘의 미션'), findsOneWidget);
    expect(find.text('광고'), findsOneWidget);
    await tap(tester, '카페');
    await tap(tester, '미션하기');
    expect(find.text('도전할 미션을 골라 주세요.'), findsOneWidget);

    await tap(tester, '아메리카노 한 잔');
    await tap(tester, '버튼으로 하기'); // 고르면 바로 시작
    expect(currentInputMode, InputMode.touch);
    expect(find.text('드시고 가세요, 가져가세요?'), findsOneWidget);
    // 카페는 가게마다 메뉴가 달라, 배너에 어느 카페의 미션인지 함께 적는다.
    expect(find.textContaining('미션: 메가MGC커피에서 따뜻한 아메리카노'), findsOneWidget);

    await tap(tester, '힌트');
    expect(find.textContaining('매장에서 먹어요"를 고르세요'), findsOneWidget);
  });

  testWidgets('로그인 없이 둘러보면 크레딧샵·미션 기록에서 로그인을 권한다', (tester) async {
    await openApp(tester, phone);
    await tap(tester, '시작하기');
    await tap(tester, '로그인 없이 둘러보기');
    // 회원 기능은 왼쪽 메뉴에 있고, 둘러보는 중이면 맨 아래 줄이 '로그인하기'다.
    await tap(tester, '메뉴');
    expect(find.text('로그인하기'), findsOneWidget);
    expect(find.text('로그아웃'), findsNothing);
    await tap(tester, '크레딧샵');
    expect(find.text('크레딧샵은 로그인하면 볼 수 있어요'), findsOneWidget);
    await tap(tester, '나중에 할게요');
    expect(find.text('크레딧샵은 로그인하면 볼 수 있어요'), findsNothing);
    await tap(tester, '메뉴');
    await tap(tester, '내 미션 기록');
    expect(find.text('내 미션 기록은 로그인하면 볼 수 있어요'), findsOneWidget);
    await tap(tester, '로그인하러 가기');
    expect(find.text('로그인 없이 둘러보기'), findsOneWidget); // 로그인 화면
    expect(tester.takeException(), isNull);
  });

  testWidgets('로그인한 첫 화면: 오늘의 미션 → 도전하면 미션 배너', (tester) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    AuthRepository.current = const Member(
      memberId: 1,
      loginId: 'tester',
      name: '김연습',
    );
    addTearDown(() {
      AuthRepository.current = null;
      endMission();
    });
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('김연습님, 오늘의 미션에 도전해 보세요.'), findsOneWidget);
    expect(find.text('오늘의 미션'), findsOneWidget);
    // 너비가 충분하면 한 줄에 세 업종이 들어간다.
    final cafeY = tester.getCenter(find.text('카페')).dy;
    expect(tester.getCenter(find.text('기차')).dy, cafeY);
    expect(tester.getCenter(find.text('병원')).dy, cafeY);
    expect(find.text('크레딧샵'), findsNothing);
    expect(find.text('내 미션 기록'), findsNothing);
    final list = find.byType(Scrollable).first;
    final bannerPosition = tester.getCenter(find.text('광고'));
    await tester.scrollUntilVisible(find.text('공항'), 300, scrollable: list);
    expect(tester.getCenter(find.text('광고')), bannerPosition);
    await tap(tester, '메뉴');
    expect(find.text('김연습님'), findsOneWidget);
    expect(find.text('0 크레딧'), findsOneWidget);
    for (final label in ['크레딧샵', '내 미션 기록', '환경설정', '로그아웃']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.byTooltip('메뉴 닫기'));
    await tester.pumpAndSettle();
    expect(find.text('로그아웃'), findsNothing);
    await tester.scrollUntilVisible(find.text('새 미션 받기'), -300, scrollable: list);

    // 서버 없이도 도전하면 해당 업종의 연습 화면에 배너가 붙는다.
    await tap(tester, '새 미션 받기');
    await tap(tester, '도전하기');
    await tap(tester, '버튼으로 하기');
    expect(currentInputMode, InputMode.touch);
    expect(currentMission.value, isNotNull);
    // 카페 미션이면 '미션: ○○에서 …'처럼 카페 이름이 앞에 붙는다.
    expect(find.textContaining(currentMission.value!.goal), findsOneWidget);
    expect(tester.takeException(), isNull); // 화면 넘침 등 오류 없음
  });

  for (final (name, size) in [('폰', phone), ('태블릿', tablet)]) {
    testWidgets('병원($name): 접수 → 본인 확인 → 진료과 → 번호표', (tester) async {
      await openApp(tester, size);
      await toMode(tester, '병원');
      expect(find.bySemanticsLabel('연습할 업무를 선택해 주세요.'), findsOneWidget);

      await tap(tester, '진료 접수');
      Future<void> press(String digits) async {
        for (final d in digits.split('')) {
          final key = find.descendant(
            of: find.byType(NumberPad),
            matching: find.widgetWithText(ElevatedButton, d),
          );
          if (key.evaluate().isEmpty) {
            await tester.scrollUntilVisible(key, 160);
          }
          await Scrollable.ensureVisible(tester.element(key), alignment: 0.5);
          await tester.pumpAndSettle();
          await tester.tap(key);
          await tester.pumpAndSettle();
        }
      }

      await press('550312');
      expect(find.bySemanticsLabel('휴대폰 번호 뒤 4자리를 눌러 주세요.'), findsOneWidget);
      await press('1234');
      await tester.tap(find.widgetWithText(ElevatedButton, '환자 확인'));
      await tester.pumpAndSettle();

      await tap(tester, '안과');
      await tap(tester, '접수하기');
      expect(find.text('대기 번호 23번'), findsOneWidget);
      expect(tester.takeException(), isNull); // 화면 넘침 등 오류 없음
    });
  }
}
