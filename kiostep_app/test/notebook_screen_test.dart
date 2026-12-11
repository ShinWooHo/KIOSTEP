import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/widgets/notebook_paper.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('짧은 다음 장이 도착해도 읽던 장의 버튼이 먼저 잘리지 않는다', (tester) async {
    Future<void> showPage(
      String id,
      double height, {
      bool loading = false,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: NotebookPaper(
                pageId: id,
                loadingNextPage: loading,
                child: SizedBox(
                  height: height,
                  child: Text(loading ? '불러오는 중' : id),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final notebook = find.byType(NotebookPaper);
    await showPage('첫 장', 360);
    final oldHeight = tester.getSize(notebook).height;
    await showPage('첫 장', 340, loading: true);
    expect(tester.getSize(notebook).height, oldHeight);
    await showPage('다음 장', 210);
    await tester.pump(const Duration(milliseconds: 224));
    expect(tester.getSize(notebook).height, oldHeight);
    expect(find.text('불러오는 중'), findsNothing);
    expect(find.text('첫 장'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 288));
    final midHeight = tester.getSize(notebook).height;
    await tester.pumpAndSettle();
    final newHeight = tester.getSize(notebook).height;
    expect(midHeight, greaterThan(newHeight));
    expect(midHeight, lessThan(oldHeight));
    expect(oldHeight - newHeight, 150);
    expect(find.text('첫 장'), findsNothing);
  });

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
    await tester.tap(find.byTooltip('환경설정'));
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
    // 로그인 없이 둘러봐도 로그인한 사람과 같은 첫 화면(오늘의 미션)으로 간다.
    expect(find.text('오늘의 미션'), findsOneWidget);
    for (final label in ['카페', '기차', '병원']) {
      final choice = find.text(label).first;
      await tester.ensureVisible(choice);
      expect(choice.hitTestable(), findsOneWidget);
    }
    expect(find.text('광고'), findsOneWidget);
    expect(find.byTooltip('음성 안내 켜기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
