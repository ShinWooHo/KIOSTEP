import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/common/mission_brief.dart';
import 'package:kiostep_app/screens/common/practice_mode_panel.dart';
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
    for (final label in ['연습하기', '미션하기']) {
      final title = find.text(label);
      expect(title.hitTestable(), findsOneWidget);
      expect(tester.getBottomRight(title).dy, lessThanOrEqualTo(adTop));
    }
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale) in const [
    (Size(320, 640), 1.0),
    (Size(320, 640), 1.4),
    (Size(360, 800), 1.2),
    (Size(390, 844), 1.2),
    (Size(412, 915), 1.4),
    (Size(960, 800), 1.2),
  ]) {
    testWidgets('$size · $scale 배율에서 카드 전체와 설명·화살표가 광고 위에 있다', (tester) async {
      await smallScreen(
        tester,
        const ModeSelectScreen(type: BusinessType.fastfood),
        size: size,
        scale: scale,
      );
      final panel = find.byType(PracticeModePanel);
      expect(
        find.descendant(of: panel, matching: find.byType(Scrollable)),
        findsNothing,
      );
      final adTop = tester.getTopLeft(find.byType(AdBanner)).dy;
      final cards = <Rect>[];
      final textTops = <double>[];
      for (final mode in PracticeMode.values) {
        final card = find.byKey(ValueKey('mode-card-${mode.name}'));
        final rect = tester.getRect(card);
        cards.add(rect);
        expect(rect.top, greaterThanOrEqualTo(tester.getTopLeft(panel).dy));
        expect(rect.bottom, lessThanOrEqualTo(adTop));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(size.width));
        final description = mode == PracticeMode.practice
            ? '안내를 따라 천천히 익혀요.'
            : '주어진 목표를 스스로 해내요.';
        expect(
          find.bySemanticsLabel('${mode.label}. $description'),
          findsOneWidget,
        );
        final title = find.text(mode.label);
        textTops.add(tester.getTopLeft(title).dy);
        final parts = [
          find.descendant(of: card, matching: find.byType(Image)),
          title,
          find.text(description),
          find.descendant(
            of: card,
            matching: find.byIcon(Icons.arrow_forward_rounded),
          ),
        ];
        var end = rect.top;
        for (final part in parts) {
          final child = tester.getRect(part);
          expect(child.top + .01, greaterThanOrEqualTo(end));
          expect(child.width, greaterThan(0));
          expect(child.height, greaterThan(0));
          expect(rect.inflate(.01).contains(child.topLeft), isTrue);
          expect(rect.inflate(.01).contains(child.bottomRight), isTrue);
          end = child.bottom;
        }
      }
      expect(cards.first.right, lessThan(cards.last.left));
      expect(cards.first.top, cards.last.top);
      expect(cards.first.size, cards.last.size);
      expect(textTops.first, closeTo(textTops.last, .01));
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
    final mission = tester.getRect(
      find.byKey(const ValueKey('mode-card-mission')),
    );
    await tester.tapAt(mission.bottomRight - const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.text('새 미션 만들기'), findsOneWidget);
  });

  testWidgets('긴 미션 안내에서 상황과 단계를 읽고 마지막 시작하기 버튼까지 누를 수 있다', (tester) async {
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
    var started = 0;
    await smallScreen(
      tester,
      Scaffold(
        body: MissionBrief(mission: mission, onStart: () => started++),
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
    // 말로 하기 / 버튼으로 하기를 고르지 않고 시작하기 하나만 있다.
    expect(find.text(InputMode.touch.label), findsNothing);
    expect(find.text(InputMode.voice.label), findsNothing);
    final button = find.text('시작하기');
    expect(button, findsOneWidget);
    await tester.ensureVisible(button);
    await tester.tap(button);
    expect(started, 1);
    expect(tester.takeException(), isNull);
  });
}
