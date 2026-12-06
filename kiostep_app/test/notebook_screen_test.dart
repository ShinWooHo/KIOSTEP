import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/widgets/notebook_paper.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('큰 글씨로 연습 중 설정을 열어도 돌아오면 가게 테마가 유지된다', (tester) async {
    voice = FakeVoiceService();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KioStepApp(settings: AppSettings()..setTextScale(1.4)),
    );
    for (final label in ['시작하기', '로그인 없이 둘러보기', '카페', '연습하기']) {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    Color primary(String title) =>
        Theme.of(tester.element(find.text(title))).colorScheme.primary;
    expect(primary('☕ 카페 고르기'), AppTheme.primary);
    await tester.tap(find.byTooltip('글씨 크기 설정'));
    await tester.pumpAndSettle();
    expect(primary('환경설정'), NotebookPaper.pen);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(primary('☕ 카페 고르기'), AppTheme.primary);
    expect(tester.takeException(), isNull);
  });

  testWidgets('가로로 짧은 큰 글씨 화면에서도 첫 화면을 스크롤해 가입할 수 있다', (tester) async {
    voice = FakeVoiceService();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 320);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KioStepApp(settings: AppSettings()..setTextScale(1.4)),
    );
    final signup = find.widgetWithText(OutlinedButton, '처음이에요 (회원가입)');
    await tester.ensureVisible(signup);
    await tester.pumpAndSettle();
    expect(signup.hitTestable(), findsOneWidget);
    await tester.tap(signup);
    await tester.pumpAndSettle();
    expect(find.text('회원가입'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('좁은 화면과 큰 글씨에서도 로그인과 업종 선택을 조작할 수 있다', (tester) async {
    voice = FakeVoiceService();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KioStepApp(settings: AppSettings()..setTextScale(1.4)),
    );
    await tester.tap(find.text('시작하기'));
    await tester.pumpAndSettle();
    final password = find.byType(TextField).last;
    await tester.showKeyboard(password);
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    await tester.ensureVisible(password);
    expect(password.hitTestable(), findsOneWidget);
    expect(
      find.widgetWithText(ElevatedButton, '로그인').hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('비밀번호 표시'));
    await tester.pump();
    expect(tester.widget<TextField>(password).obscureText, isFalse);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    final browse = find.text('로그인 없이 둘러보기');
    await tester.ensureVisible(browse);
    await tester.tap(browse);
    await tester.pumpAndSettle();
    for (final label in ['카페', '기차', '병원']) {
      final choice = find.widgetWithText(OutlinedButton, label);
      await tester.ensureVisible(choice);
      expect(choice.hitTestable(), findsOneWidget);
      expect(tester.getSize(choice).height, greaterThanOrEqualTo(56));
    }
    expect(find.text('업종 선택'), findsOneWidget);
    expect(find.text('광고'), findsOneWidget);
    expect(find.byTooltip('안내 다시 듣기'), findsOneWidget);
    expect(find.byTooltip('말로 하기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
