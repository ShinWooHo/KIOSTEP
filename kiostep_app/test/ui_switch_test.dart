import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/classic/screens/common/category_screen.dart'
    as classic;
import 'package:kiostep_app/classic/screens/common/login_screen.dart'
    as classic;
import 'package:kiostep_app/classic/screens/common/mode_select_screen.dart'
    as classic;
import 'package:kiostep_app/classic/screens/common/start_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/common/category_screen.dart';
import 'package:kiostep_app/screens/common/login_screen.dart';
import 'package:kiostep_app/screens/common/mode_select_screen.dart';
import 'package:kiostep_app/screens/common/settings_screen.dart';
import 'package:kiostep_app/screens/common/start_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<AppSettings> _pump(WidgetTester tester, Widget home) async {
  final settings = AppSettings();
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

  testWidgets('기본은 새 화면이고, 직관적인 화면을 켜면 그 자리에서 예전 화면으로 바뀐다', (
    tester,
  ) async {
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

  testWidgets('직관적인 화면에서 들어간 화면도 직관적인 화면을 끄면 새 화면이 된다', (
    tester,
  ) async {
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
