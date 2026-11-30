import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/hospital_models.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/common/mode_select_screen.dart';
import 'package:kiostep_app/screens/hospital/hospital_home_screen.dart';
import 'package:kiostep_app/widgets/number_pad.dart';
import 'package:kiostep_app/widgets/korean_guide_text.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('큰 글씨에서도 마지막 어절과 마침표가 한 줄에 남는다', (tester) async {
    for (final width in [195.0, 218.0, 238.0, 285.0]) {
      for (final ending in ['확인해 주세요.', '입력하세요.', '있어요.']) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
              child: Center(
                child: SizedBox(
                  width: width,
                  child: KoreanGuideText(
                    '연습 안내 $ending',
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
            ),
          ),
        );
        final finder = find.descendant(
          of: find.byType(KoreanGuideText),
          matching: find.byType(RichText),
        );
        final paragraph = tester.renderObject<RenderParagraph>(finder);
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(
            baseOffset: '연습 안내 $ending'.lastIndexOf(' ') + 1,
            extentOffset: paragraph.text
                .toPlainText(includeSemanticsLabels: false)
                .length,
          ),
        );
        expect(
          boxes.map((box) => box.top).toSet(),
          hasLength(1),
          reason: '$width · $ending',
        );
      }
    }
  });
  Future<void> tap(WidgetTester tester, Finder target) async {
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(target, 160);
    }
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String text) =>
      tap(tester, find.text(text));

  Future<void> openHospital(WidgetTester tester, {double width = 390}) async {
    voice = FakeVoiceService();
    await tester.binding.setSurfaceSize(Size(width, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final settings = AppSettings()..setTextScale(1.4);
    await tester.pumpWidget(KioStepApp(settings: settings));
    final context = tester.element(find.text('시작하기'));
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const HospitalHomeScreen()));
    await tester.pumpAndSettle();
  }

  Future<void> identify(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      await tap(
        tester,
        find.descendant(
          of: find.byType(NumberPad),
          matching: find.widgetWithText(ElevatedButton, digit),
        ),
      );
    }
    await tap(tester, find.widgetWithText(ElevatedButton, '환자 확인'));
  }

  void expectSingleLine(WidgetTester tester, String value) {
    final paragraph = tester.renderObject<RenderParagraph>(find.text(value));
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: value.length),
    );
    expect(boxes.map((box) => box.top).toSet(), hasLength(1), reason: value);
  }

  for (final width in [320.0, 412.0]) {
    testWidgets('폭 $width에서 큰 글자 업무명은 한 줄로 읽힌다', (tester) async {
      await openHospital(tester, width: width);
      for (final label in ['예약 확인', '진료 접수', '진료비 수납', '서류 발급']) {
        expectSingleLine(tester, label);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('예약 환자는 예약 내역을 보고 도착을 확인한다', (tester) async {
    await openHospital(tester);

    await choose(tester, '예약 확인');
    await identify(tester, '5503121234');
    expect(find.text('예약 내역'), findsOneWidget);
    expect(find.text('본관 2층 내과 3진료실'), findsOneWidget);
    expectSingleLine(tester, '본관 2층 내과 3진료실');
    await choose(tester, '도착 확인');
    expect(find.text('도착 확인 완료'), findsOneWidget);
    expect(find.textContaining('본관 2층 내과 3진료실 앞에서'), findsOneWidget);
    expect(find.text('대기 번호 23번'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('병원 미션 목록에서 새 과제를 뽑고 완료하면 업무에 맞게 채점한다', (tester) async {
    voice = FakeVoiceService();
    await tester.binding.setSurfaceSize(const Size(412, 880));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(endMission);
    await tester.pumpWidget(KioStepApp(settings: AppSettings()));
    Navigator.of(tester.element(find.text('시작하기')))
        .push(practiceModeRoute(BusinessType.hospital, PracticeMode.mission));
    await tester.pumpAndSettle();
    await choose(tester, '새 미션 만들기');
    await choose(tester, '버튼으로 하기');
    final goal = currentMission.value!.hospitalGoal!;
    await choose(tester, '서류 발급');
    await identify(tester, '0102039876');
    await choose(tester, '처방전 출력');
    expect(
      find.text(
        goal.service == HospitalService.certificate ? '🎉 미션 성공!' : '😢 미션 실패',
      ),
      findsOneWidget,
    );
    await choose(tester, '끝내기');
    expect(find.text('새 미션 만들기'), findsOneWidget);
    expect(currentMission.value, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('예약 없이 방문한 환자는 진료과를 선택한다', (tester) async {
    await openHospital(tester);

    await choose(tester, '진료 접수');
    await identify(tester, '5503121234');
    await choose(tester, '정형외과');
    await choose(tester, '접수하기');
    expect(find.text('접수 완료'), findsOneWidget);
    expect(find.textContaining('정형외과 앞에서'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('환자 확인 후 금액 확인, 카드 결제, 서류 수령으로 이동한다', (tester) async {
    await openHospital(tester);
    await choose(tester, '진료비 수납');
    await identify(tester, '0000000000');
    expect(find.text('12,300원'), findsOneWidget);
    expectSingleLine(tester, '12,300원');
    await choose(tester, '카드 결제로 이동');
    final card = find.byKey(const ValueKey('hospital-payment-card'));
    await tester.ensureVisible(card);
    await tester.timedDrag(
      card,
      const Offset(0, 40),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('카드를 조금 더 아래로 밀어 주세요.'), findsOneWidget);
    expect(find.text('카드 회수 · 서류 받기'), findsNothing);
    await tester.timedDrag(
      card,
      const Offset(0, 120),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    await choose(tester, '카드 회수 · 서류 받기');
    expect(find.text('수납 완료'), findsOneWidget);
    expect(find.text('영수증 1장 · 처방전 1장'), findsOneWidget);
    expect(find.text('진료비 계산서·영수증'), findsOneWidget);
    expect(find.text('원외 처방전'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
