import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/data/fastfood_kiosk_layout.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/screens/fastfood/fastfood_kiosk.dart';
import 'package:material_ui/material_ui.dart'
    show Icons, MaterialApp, MediaQuery, Scrollable, TextScaler, ValueKey;

/// 패스트푸드 키오스크 화면 구성: 열 때마다 바뀌고, 어느 구성이든 끝까지 주문할 수 있다.
void main() {
  tearDown(() => FastfoodKioskLayout.pinned = null);

  test('바로 전과 같은 배치는 나오지 않고, 모든 배치가 나올 수 있다', () {
    final seen = <String>{};
    FastfoodKioskLayout? last;
    for (var i = 0; i < 200; i++) {
      final l = FastfoodKioskLayout.next();
      if (last != null) expect(l.sameArrangement(last), isFalse);
      seen.add('$l');
      last = l;
    }
    expect(seen.length, 8);
    expect(FastfoodKioskLayout.all.length, 8);
  });

  Future<void> open(
    WidgetTester tester, {
    required Size size,
    required double scale,
    Mission? mission,
  }) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(endMission);
    if (mission != null) startMission(mission);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const FastfoodKiosk(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f.first);
    await tester.pumpAndSettle();
    await tester.tap(f.first);
    await tester.pumpAndSettle();
  }

  /// 메뉴 목록(화면에서 맨 뒤의 스크롤)을 [text]가 보일 때까지 민다.
  Future<void> scrollMenuTo(WidgetTester tester, String text, double delta) async {
    await tester.scrollUntilVisible(
      find.text(text),
      delta,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  // (화면 크기, 글씨 배율): 보통 휴대폰에 '크게', 작은 휴대폰에 '아주 크게'.
  const phones = {
    '휴대폰·크게': (Size(384, 832), 1.2),
    '작은 휴대폰·아주 크게': (Size(360, 740), 1.4),
  };

  final mission = MockMissions.all.firstWhere((m) => m.id == 'fast2');
  final burgers = FastfoodBrand.mcdonalds.burgers;

  for (final layout in FastfoodKioskLayout.all) {
    for (final phone in phones.entries) {
      testWidgets('${phone.key}: $layout 에서 미션대로 주문할 수 있다', (tester) async {
        FastfoodKioskLayout.pinned = layout;
        await open(
          tester,
          size: phone.value.$1,
          scale: phone.value.$2,
          mission: mission,
        );

        // 식사 방법: 매장·포장 순서가 구성대로 나온다.
        final dineIn = tester.getRect(find.text('매장에서\n식사'));
        final takeOut = tester.getRect(find.text('포장'));
        expect(takeOut.left < dineIn.left, layout.takeOutFirst);
        await tap(tester, find.text('매장에서\n식사'));

        // 분류: 위에 가로로 또는 왼쪽에 세로로 놓인다.
        final side = layout.categoryNav == CategoryNav.side;
        final burgerTab = tester.getRect(find.text('버거'));
        final drinkTab = tester.getRect(find.text('음료'));
        if (side) {
          expect(drinkTab.top, greaterThan(burgerTab.bottom));
          expect(drinkTab.left, lessThan(burgerTab.right));
        } else {
          expect(drinkTab.left, greaterThan(burgerTab.right));
        }

        // 메뉴: 목록이면 한 줄에 하나, 사진 카드면(분류가 위일 때) 한 줄에 둘.
        // 작은 화면에서는 둘째 메뉴가 화면 아래에 있을 수 있어 가려진 것도 찾는다.
        final first = tester.getRect(find.text(burgers[0].name));
        final second = tester.getRect(
          find.text(burgers[1].name, skipOffstage: false),
        );
        final twoColumns = layout.menuStyle == MenuDisplay.grid && !side;
        expect(second.left > first.right, twoColumns);
        // 담기 표시(+)는 넓은 목록에만 있다.
        expect(
          find.byIcon(Icons.add_circle),
          layout.menuStyle == MenuDisplay.list && !side
              ? findsWidgets
              : findsNothing,
        );

        // 맨 아래 메뉴까지 밀어도 넘치는 곳이 없고, 사이드·음료도 나온다.
        await scrollMenuTo(tester, burgers.last.name, 200);
        expect(tester.takeException(), isNull);
        await tap(tester, find.text('사이드'));
        expect(find.text(fastfoodSides.last.name), findsOneWidget);
        await tap(tester, find.text('음료'));
        await scrollMenuTo(tester, fastfoodDrinks.last.name, 200);
        expect(tester.takeException(), isNull);
        await tap(tester, find.text('버거'));
        await scrollMenuTo(tester, '빅맥', -200);

        // 빅맥 세트를 그대로 담고 결제까지.
        await tap(tester, find.text('빅맥'));
        await tap(tester, find.text('세트'));
        await tap(tester, find.text('7,500원 담기'));
        await tap(tester, find.text('아니요, 그대로'));
        await tap(tester, find.textContaining('주문하기'));
        await tap(tester, find.textContaining('결제하기'));
        // 결제 수단은 세 가지다. 작은 화면에서는 목록을 내려야 보인다.
        expect(find.text('카드 결제'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('쿠폰 사용'),
          80,
          scrollable: find.byType(Scrollable).last,
        );
        expect(tester.takeException(), isNull);
        await tap(tester, find.text('휴대폰 결제'));
        // 결제기 창이 화면에 넘치지 않고, 휴대폰 그림을 눌러 대면 주문이 끝난다.
        expect(tester.takeException(), isNull);
        await tap(tester, find.byKey(const ValueKey('pay-device')));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text('미션 성공!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
