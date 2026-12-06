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
  Future<void> smallScreen(WidgetTester tester, Widget page) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    voice = FakeVoiceService();
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings()..setTextScale(1.4),
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.4)),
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
