import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/screens/common/mission_report_screen.dart';
import 'package:kiostep_app/screens/common/mission_record_list_screen.dart';
import 'package:kiostep_app/widgets/step_kiosk.dart';
import 'package:kiostep_app/widgets/notebook_theme.dart';
import 'package:kiostep_app/widgets/practice_tone.dart';
import 'package:kiostep_app/classic/screens/common/settings_screen.dart'
    as classic;
import 'package:kiostep_app/classic/screens/common/category_screen.dart'
    as classic;
import 'package:kiostep_app/classic/screens/common/login_screen.dart'
    as classic;
import 'package:kiostep_app/classic/screens/common/mode_select_screen.dart'
    as classic;
import 'package:kiostep_app/classic/screens/common/start_screen.dart'
    as classic;
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/common/category_screen.dart';
import 'package:kiostep_app/screens/common/login_screen.dart';
import 'package:kiostep_app/screens/common/mode_select_screen.dart';
import 'package:kiostep_app/screens/common/settings_screen.dart';
import 'package:kiostep_app/screens/common/start_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<AppSettings> _pump(
  WidgetTester tester,
  Widget home, {
  AppSettings? initial,
}) async {
  final settings = initial ?? AppSettings();
  await tester.pumpWidget(
    AppSettingsScope(
      settings: settings,
      child: MaterialApp(theme: AppTheme.light(), home: home),
    ),
  );
  await tester.pumpAndSettle();
  return settings;
}

void main() {
  tearDown(() => AppSettings.classicNow = false);

  testWidgets('직관적인 시작 화면에서 연 설정을 끄면 로그인과 시작 화면도 기본 모양으로 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      const StartScreen(),
      initial: AppSettings(classicUi: true),
    );
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.byType(classic.LoginScreen), findsOneWidget);

    await tester.tap(find.byTooltip('환경설정'));
    await tester.pumpAndSettle();
    expect(find.byType(classic.SettingsScreen), findsOneWidget);
    final toggle = find.byKey(const ValueKey('classic-ui-switch'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(classic.SettingsScreen), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(classic.LoginScreen), findsNothing);
    expect(find.text('로그인 없이 둘러보기'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(classic.StartScreen), findsNothing);
  });

  testWidgets('화면 모드를 바꾸면 카드 테두리와 그림자만 바뀌고 입력한 글자와 버튼이 유지된다', (tester) async {
    var taps = 0;
    final settings = await _pump(
      tester,
      Scaffold(
        body: NotebookTheme(
          child: ToneCard(
            tone: ToneColors.practice,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TextField(),
                KioskCard(onTap: () => taps++, child: const Text('메뉴 고르기')),
              ],
            ),
          ),
        ),
      ),
      initial: AppSettings(classicUi: true),
    );
    final card = find.byType(KioskCard);
    BoxDecoration decoration() =>
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(of: card, matching: find.byType(DecoratedBox))
                      .first,
                )
                .decoration
            as BoxDecoration;
    double borderWidth() =>
        (tester
                    .widget<Material>(
                      find
                          .descendant(of: card, matching: find.byType(Material))
                          .first,
                    )
                    .shape!
                as RoundedRectangleBorder)
            .side
            .width;

    await tester.enterText(find.byType(TextField), '연습');
    final input = tester.state(find.byType(EditableText));
    expect(decoration().boxShadow, isEmpty);
    expect(borderWidth(), 1.2);
    await tester.tap(find.text('메뉴 고르기'));
    settings.setClassicUi(false);
    await tester.pumpAndSettle();
    expect(decoration().boxShadow, isNotEmpty);
    expect(borderWidth(), 2);
    await tester.tap(find.text('메뉴 고르기'));
    settings.setClassicUi(true);
    await tester.pumpAndSettle();
    expect(decoration().boxShadow, isEmpty);
    expect(tester.state(find.byType(EditableText)), same(input));
    expect(find.text('연습'), findsOneWidget);
    expect(taps, 2);
  });

  for (final page in [
    const MissionRecordListScreen(),
    const MissionReportScreen(),
  ]) {
    testWidgets('${page.runtimeType}의 공통 버튼도 현재 화면 설정을 따른다', (tester) async {
      final settings = await _pump(tester, page);
      Color? buttonColor() =>
          Theme.of(tester.element(find.byType(AppBar)))
              .elevatedButtonTheme
              .style
              ?.backgroundColor
              ?.resolve({});
      expect(buttonColor(), isNot(AppTheme.primary));
      settings.setClassicUi(true);
      await tester.pumpAndSettle();
      expect(buttonColor(), AppTheme.primary);
      settings.setClassicUi(false);
      await tester.pumpAndSettle();
      expect(buttonColor(), isNot(AppTheme.primary));
    });
  }

  testWidgets('기본은 새 화면이고, 직관적인 화면을 켜면 그 자리에서 예전 화면으로 바뀐다', (tester) async {
    final settings = await _pump(tester, const StartScreen());
    expect(find.byType(classic.StartScreen), findsNothing);

    settings.setClassicUi(true);
    await tester.pumpAndSettle();
    expect(find.byType(classic.StartScreen), findsOneWidget);

    settings.setClassicUi(false);
    await tester.pumpAndSettle();
    expect(find.byType(classic.StartScreen), findsNothing);
  });

  testWidgets('예전 화면에서도 연습하기·미션하기를 고를 수 있다', (tester) async {
    final settings = await _pump(
      tester,
      const ModeSelectScreen(type: BusinessType.cafe),
    );
    settings.setClassicUi(true);
    await tester.pumpAndSettle();
    expect(find.byType(classic.ModeSelectScreen), findsOneWidget);
    expect(find.text('연습하기'), findsWidgets);
    expect(find.text('미션하기'), findsWidgets);
  });

  testWidgets('설정의 직관적인 화면 단추로 바꾼다', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = await _pump(tester, const SettingsScreen());
    final toggle = find.byKey(const ValueKey('classic-ui-switch'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(settings.classicUi, isTrue);
    // 예전 설정 화면에도 같은 단추가 있어 다시 끌 수 있다.
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(settings.classicUi, isFalse);
  });

  testWidgets('직관적인 화면에서 들어간 화면도 직관적인 화면을 끄면 새 화면이 된다', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final settings = await _pump(tester, const StartScreen());
    settings.setClassicUi(true);
    await tester.pumpAndSettle();

    // 직관적인 시작 화면에서 로그인 화면으로 간다.
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    expect(find.byType(classic.LoginScreen), findsOneWidget);

    // 직관적인 화면을 끄면 그 자리의 로그인 화면도 새 화면으로 바뀐다.
    settings.setClassicUi(false);
    await tester.pumpAndSettle();
    expect(find.byType(classic.LoginScreen), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('직관적인 업종 고르기에서 연 연습 방식 화면도 설정을 따른다', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final settings = await _pump(tester, const CategoryScreen());
    settings.setClassicUi(true);
    await tester.pumpAndSettle();
    expect(find.byType(classic.CategoryScreen), findsOneWidget);

    await tester.tap(find.text('카페').first);
    await tester.pumpAndSettle();
    expect(find.byType(classic.ModeSelectScreen), findsOneWidget);

    settings.setClassicUi(false);
    await tester.pumpAndSettle();
    expect(find.byType(classic.ModeSelectScreen), findsNothing);
    expect(find.byType(ModeSelectScreen), findsOneWidget);
  });
}
