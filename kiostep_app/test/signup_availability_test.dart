import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/screens/common/signup_screen.dart';
import 'package:material_ui/material_ui.dart';

class _Auth extends AuthRepository {
  final checks = <String>[];
  final responses = <Completer<bool>>[];
  int signupAttempts = 0;

  @override
  Future<bool> isLoginIdAvailable(String loginId) {
    checks.add(loginId);
    final response = Completer<bool>();
    responses.add(response);
    return response.future;
  }

  @override
  Future<Member> signup({
    required String loginId,
    required String password,
    required String name,
    required DateTime birthDate,
  }) async {
    signupAttempts++;
    throw AuthException('가입할 때 다른 사람이 먼저 사용했어요.', statusCode: 409);
  }
}

Future<_Auth> _open(WidgetTester tester) async {
  final auth = _Auth();
  voice = FakeVoiceService();
  await tester.pumpWidget(
    AppSettingsScope(
      settings: AppSettings(),
      child: MaterialApp(
        theme: AppTheme.light(),
        home: SignupScreen(repository: auth),
      ),
    ),
  );
  return auth;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.pump();
  final button = find.text(label);
  // 아래 '가입하기' 단추 띠에 가리지 않게 화면 가운데로 끌어온다.
  await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
  await tester.pump();
  await tester.tap(button);
  await tester.pump();
}

void main() {
  testWidgets('아이디를 수정하면 이전 요청의 늦은 응답이 새 결과를 덮어쓰지 않는다', (tester) async {
    final auth = await _open(tester);
    final id = find.byType(TextField).at(1);
    await tester.enterText(id, ' a ');
    await _tap(tester, '아이디 중복확인');
    expect(find.text('아이디는 4~30자로 정해 주세요.'), findsOneWidget);
    expect(auth.checks, isEmpty);

    await tester.enterText(id, 'first_user');
    await _tap(tester, '아이디 중복확인');
    await tester.enterText(id, 'other_user');
    await tester.enterText(id, ' first_user ');
    await _tap(tester, '아이디 중복확인');
    expect(auth.checks, ['first_user', 'first_user']);
    auth.responses.last.complete(false);
    await tester.pump();
    auth.responses.first.complete(true);
    await tester.pump();
    expect(find.text('이미 사용 중인 아이디예요.'), findsOneWidget);
    expect(find.text('사용할 수 있는 아이디예요.'), findsNothing);
    await tester.enterText(id, 'new_user');
    await tester.pump();
    expect(find.text('이미 사용 중인 아이디예요.'), findsNothing);
  });

  testWidgets('중복확인 후 가입 시점에 아이디가 선점되면 사용 중으로 표시한다', (tester) async {
    final auth = await _open(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '김영희');
    await tester.enterText(fields.at(1), 'new_user');
    await _tap(tester, '아이디 중복확인');
    auth.responses.single.complete(true);
    await tester.pump();
    expect(find.text('사용할 수 있는 아이디예요.'), findsOneWidget);

    await tester.enterText(fields.at(2), 'pw1234');
    await tester.enterText(fields.at(3), 'pw1234');
    await tester.enterText(fields.at(4), '550312');
    await _tap(tester, '가입하기');
    expect(auth.signupAttempts, 1);
    expect(find.text('이미 사용 중인 아이디예요.'), findsOneWidget);
    expect(find.text('사용할 수 있는 아이디예요.'), findsNothing);
    await _tap(tester, '가입하기');
    expect(auth.signupAttempts, 1);
  });
}
