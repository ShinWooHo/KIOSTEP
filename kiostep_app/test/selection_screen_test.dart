import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/common/mission_brief.dart';

import 'package:kiostep_app/screens/common/mode_select_screen.dart';
import 'package:kiostep_app/widgets/ad_banner.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> smallScreen(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(320, 640),
    double scale = 1.4,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    voice = FakeVoiceService();
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings()..setTextScale(scale),
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('작은 화면의 첫 뷰에서 연습과 미션 제목을 모두 선택할 수 있다', (tester) async {
    await smallScreen(
      tester,
      const ModeSelectScreen(type: BusinessType.fastfood),
    );
    final adTop = tester.getTopLeft(find.byType(AdBanner)).dy;
    final heading = tester.renderObject<RenderParagraph>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().replaceAll('\u2060', '') == '어떻게 연습할까요?',
      ),
    );
    final display = heading.text.toPlainText(includeSemanticsLabels: false);
    final word = heading.getBoxesForSelection(
      TextSelection(
        baseOffset: display.indexOf('연'),
        extentOffset: display.length,
      ),
    );
    expect(word, isNotEmpty);
    expect(word.map((box) => box.top).toSet(), hasLength(1));
    for (final label in ['연습하기', '미션하기']) {
      final title = find.text(label);
      expect(title.hitTestable(), findsOneWidget);
      expect(tester.getBottomRight(title).dy, lessThanOrEqualTo(adTop));
    }
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale, stacked) in const [
    (Size(320, 640), 1.0, true),
    (Size(320, 640), 1.4, true),
    (Size(320, 568), 2.0, true),
    (Size(360, 800), 1.2, true),
    (Size(390, 844), 1.2, false),
    (Size(412, 915), 1.4, true),
    (Size(960, 800), 1.2, false),
  ]) {
    testWidgets('$size · $scale 배율에서 카드가 읽을 수 있는 방향으로 배치된다', (tester) async {
      await smallScreen(
        tester,
        const ModeSelectScreen(type: BusinessType.fastfood),
        size: size,
        scale: scale,
      );
      Finder card(PracticeMode mode) =>
          find.byKey(ValueKey('mode-card-${mode.name}'));
      Finder arrow(PracticeMode mode) => find.descendant(
        of: card(mode),
        matching: find.byIcon(Icons.arrow_forward_rounded),
      );

      final left = tester.getRect(card(PracticeMode.practice));
      final right = tester.getRect(card(PracticeMode.mission));
      expect(left.width, right.width);
      if (stacked) {
        expect(left.bottom, lessThan(right.top));
        expect(left.left, right.left);
      } else {
        expect(left.right, lessThan(right.left));
        expect(left.top, right.top);
        expect(left.size, right.size);
        expect(
          tester.getTopLeft(find.text('연습하기')).dy,
          closeTo(tester.getTopLeft(find.text('미션하기')).dy, .01),
        );
        expect(
          tester.getCenter(arrow(PracticeMode.practice)).dy,
          closeTo(tester.getCenter(arrow(PracticeMode.mission)).dy, .01),
        );
      }

      for (final mode in PracticeMode.values) {
        final parts = [
          find.descendant(of: card(mode), matching: find.byType(Image)),
          find.text(mode.label),
          find.text(mode.description),
          arrow(mode),
        ];
        final bounds = tester.getRect(card(mode));
        expect(bounds.left, greaterThanOrEqualTo(0));
        expect(bounds.right, lessThanOrEqualTo(size.width));
        final children = parts.map(tester.getRect).toList();
        for (var i = 0; i < children.length; i++) {
          final rect = children[i];
          expect(rect.isEmpty, isFalse);
          expect(bounds.inflate(.01).contains(rect.topLeft), isTrue);
          expect(bounds.inflate(.01).contains(rect.bottomRight), isTrue);
          for (final other in children.skip(i + 1)) {
            expect(rect.overlaps(other), isFalse);
          }
        }
        await tester.ensureVisible(arrow(mode));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel('${mode.label}. ${mode.description}'),
          findsOneWidget,
        );
        expect(arrow(mode).hitTestable(), findsOneWidget);
        final adTop = tester.getTopLeft(find.byType(AdBanner)).dy;
        expect(tester.getBottomRight(arrow(mode)).dy, lessThanOrEqualTo(adTop));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('선택 카드의 반대쪽 모서리도 각각 해당 화면을 연다', (tester) async {
    await smallScreen(tester, const ModeSelectScreen(type: BusinessType.cafe));
    final practice = tester.getRect(
      find.byKey(const ValueKey('mode-card-practice')),
    );
    await tester.tapAt(practice.topLeft + const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.text('어느 카페에서 주문해 볼까요?'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('mode-card-mission')));
    await tester.pumpAndSettle();
    final mission = tester.getRect(
      find.byKey(const ValueKey('mode-card-mission')),
    );
    await tester.tapAt(mission.bottomRight - const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.text('새 미션 만들기'), findsOneWidget);
  });

  testWidgets('긴 미션 안내에서 상황과 단계를 읽고 마지막 입력 방식까지 누를 수 있다', (tester) async {
    const mission = Mission(
      id: 'preview',
      type: BusinessType.train,
      title: '가족과 함께 내일 아침 출발하는 기차표 구하기',
      goal: '내일 대전으로 가는 기차표를 어른 한 명으로 사세요.',
      story: '가족을 만나러 대전에 가는 길이에요.',
      steps: ['대전 선택', '어른 한 명 선택'],
      level: MissionLevel.normal,
      timeLimitSec: 90,
      hints: ['도착할 역을 먼저 골라요.'],
    );
    InputMode? picked;
    await smallScreen(
      tester,
      Scaffold(
        body: MissionBrief(mission: mission, onPick: (mode) => picked = mode),
      ),
    );
    for (final label in [
      mission.title,
      mission.story!,
      mission.goal,
      ...mission.steps,
      '제한 시간 1분 30초',
      '힌트 1개',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    final button = find.text(InputMode.touch.label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    expect(picked, InputMode.touch);
    expect(tester.takeException(), isNull);
  });
}
