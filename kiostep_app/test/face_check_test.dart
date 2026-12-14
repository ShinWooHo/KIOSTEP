import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/face_repository.dart';
import 'package:kiostep_app/screens/common/signup_screen.dart';
import 'package:kiostep_app/widgets/age_verify_card.dart';
import 'package:material_ui/material_ui.dart';

const _memberId = 7;

/// 서버 대신 가입을 받아 준다. 회원 번호는 늘 [_memberId].
class FakeAuthRepository extends AuthRepository {
  int signups = 0;

  /// '생년월일 고치기'로 고친 생년월일들.
  final changedBirths = <DateTime>[];

  @override
  Future<Member> signup({
    required String loginId,
    required String password,
    required String name,
    required DateTime birthDate,
  }) async {
    signups++;
    return Member(
      memberId: _memberId,
      loginId: loginId,
      name: name,
      birthYear: birthDate.year,
      birthDate: birthDate,
    );
  }

  @override
  Future<Member> changeBirthDate(int memberId, DateTime birthDate) async {
    changedBirths.add(birthDate);
    return Member(
      memberId: memberId,
      loginId: 'younghee',
      name: '김영희',
      birthYear: birthDate.year,
      birthDate: birthDate,
    );
  }
}

/// [age]세가 되는 해의 1월 1일을 주민등록번호 앞자리로. 예) 70 → 560101
String birthForAge(int age) =>
    '${((DateTime.now().year - age) % 100).toString().padLeft(2, '0')}0101';

/// 서버 대신 정해 둔 결과를 돌려준다. null이면 서버에 못 붙은 경우.
class FakeFaceRepository extends FaceRepository {
  FakeFaceRepository(this.result);

  AgeVerify? result;

  /// 나이 확인을 요청받은 회원 번호들.
  final asked = <int>[];

  @override
  Future<AgeVerify?> verifyAge(int memberId, Uint8List jpeg) async {
    asked.add(memberId);
    return result;
  }
}

late AppSettings settings;
late FakeAuthRepository auth;
late FakeFaceRepository face;

/// 회원가입 화면을 열고 칸을 채워 '가입하기'를 누른다. 얼굴 확인에 서버는 [result]라고 답한다.
Future<void> signup(
  WidgetTester tester,
  AgeVerify? result, {
  String birth = '550312',
  String pwConfirm = 'pw1234',
}) async {
  voice = FakeVoiceService();
  settings = AppSettings();
  auth = FakeAuthRepository();
  face = FakeFaceRepository(result);
  // 가입하면 그 회원으로 로그인되므로, 다음 테스트에 남지 않게 지운다.
  addTearDown(() => AuthRepository.current = null);
  await tester.pumpWidget(
    AppSettingsScope(
      settings: settings,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SignupScreen(
                    repository: auth,
                    faceRepository: face,
                    takePhoto: () async => Uint8List(0),
                  ),
                ),
              ),
              child: const Text('처음이에요'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('처음이에요'));
  await tester.pumpAndSettle();
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), '김영희');
  await tester.enterText(fields.at(1), 'younghee');
  await tester.enterText(fields.at(2), 'pw1234');
  await tester.enterText(fields.at(3), pwConfirm);
  await tester.enterText(fields.at(4), birth);
  await tester.tap(find.text('가입하기'));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
  // 본인 확인을 통과한 뒤 묻는 화면 모양은 따로 확인하는 테스트 말고는 "아니요"로 넘긴다.
  await answerStartQuestions(tester);
}

Future<void> answerStartQuestions(
  WidgetTester tester, {
  bool classic = false,
}) async {
  for (final (key, yes) in [('ask-classic-ui', classic)]) {
    final dialog = find.byKey(ValueKey(key));
    if (dialog.evaluate().isEmpty) continue;
    await tester.tap(
      find.descendant(of: dialog, matching: find.text(yes ? '네' : '아니요')),
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  const senior = AgeVerify(
    faceFound: true,
    ageVerified: true,
    recommendVoice: true,
  );
  const young = AgeVerify(
    faceFound: true,
    ageVerified: true,
    recommendVoice: false,
  );
  const mismatch = AgeVerify(
    faceFound: true,
    ageVerified: false,
    recommendVoice: false,
  );
  const noFace = AgeVerify(
    faceFound: false,
    ageVerified: false,
    recommendVoice: false,
  );

  final canEarn = find.textContaining('미션을 깨면 크레딧이 쌓여요');
  final cannotEarn = find.textContaining('얼굴 인식이 되지 않아서 크레딧은 쌓을 수 없어요');

  testWidgets('F-A01 가입하면 작은 창으로 얼굴 확인을 권하고, 방금 가입한 회원으로 확인한다', (tester) async {
    await signup(tester, young);
    expect(auth.signups, 1);
    expect(find.byType(Dialog), findsOneWidget); // 새 화면이 아니라 작은 창
    expect(find.textContaining('미션 크레딧을 쌓을 수 있어요'), findsOneWidget);

    await tap(tester, '카메라로 확인하기');
    expect(face.asked, [_memberId]);
    expect(find.text('가입이 끝났어요'), findsOneWidget);
    expect(canEarn, findsOneWidget);
    expect(find.text('음성 안내를 켜 드릴까요?'), findsNothing); // 젊어 보이면 묻지 않는다
    expect(settings.voiceGuideEnabled, isFalse);

    // 가입한 회원으로 바로 로그인해서, 로그인 화면을 거치지 않고 첫 화면으로 들어간다.
    expect(AuthRepository.current?.memberId, _memberId);
    expect(AuthRepository.current?.ageVerified, isTrue);
    await tap(tester, '확인');
    expect(find.text('오늘의 미션'), findsOneWidget);
    expect(find.text('김영희님, 오늘의 미션에 도전해 보세요.'), findsOneWidget);
    expect(find.text('처음이에요'), findsNothing);
  });

  testWidgets('F-A01 나이 확인을 통과하면 음성 안내를 권하고, 켜 달라고 하면 켠다', (tester) async {
    await signup(tester, senior);
    await tap(tester, '카메라로 확인하기');
    expect(find.text('음성 안내를 켜 드릴까요?'), findsOneWidget);
    expect(settings.voiceGuideEnabled, isFalse); // 묻기만 하고 아직 바꾸지 않는다

    await tap(tester, '네, 켜 주세요');
    expect(settings.voiceGuideEnabled, isTrue);
    expect(canEarn, findsOneWidget);
  });

  testWidgets('F-A01 음성 안내를 사양해도 나이는 확인된 것이다', (tester) async {
    await signup(tester, senior);
    await tap(tester, '카메라로 확인하기');
    await tap(tester, '괜찮아요');
    expect(settings.voiceGuideEnabled, isFalse);
    expect(canEarn, findsOneWidget);
  });

  testWidgets('F-A01 생년월일과 맞지 않으면 가입은 되지만 크레딧을 못 쌓는다고 알려 준다', (tester) async {
    await signup(tester, mismatch);
    await tap(tester, '카메라로 확인하기');
    expect(find.text('적어 주신 생년월일과 얼굴이 맞지 않아 보여요.'), findsOneWidget);
    expect(find.text('다시 하기'), findsOneWidget);

    await tap(tester, '건너뛰기');
    expect(find.text('가입이 끝났어요'), findsOneWidget);
    expect(cannotEarn, findsOneWidget);
    expect(canEarn, findsNothing);
  });

  testWidgets('F-A01 55세 아래 회원은 크레딧을 모을 수 없는 까닭을 알려 준다', (tester) async {
    await signup(tester, mismatch, birth: birthForAge(50));
    await tap(tester, '카메라로 확인하기');
    expect(find.text('크레딧은 55세 이상 회원만 모을 수 있어요.'), findsOneWidget);
    expect(find.text('적어 주신 생년월일과 얼굴이 맞지 않아 보여요.'), findsNothing);
  });

  testWidgets('얼굴이 맞지 않으면 생년월일을 고치러 돌아가, 고친 생년월일로 다시 확인한다', (tester) async {
    await signup(tester, mismatch, birth: birthForAge(50));
    await tap(tester, '카메라로 확인하기');
    expect(find.text('생년월일 고치기'), findsOneWidget);

    await tap(tester, '생년월일 고치기');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('얼굴 다시 확인하기'), findsOneWidget);
    // 아이디와 비밀번호는 이미 정해져 고칠 수 없고, 생년월일 칸만 고칠 수 있다.
    final fields = find.byType(TextField);
    expect(tester.widget<TextField>(fields.at(1)).enabled, isFalse);
    expect(tester.widget<TextField>(fields.at(4)).enabled, isTrue);

    face.result = senior;
    await tester.enterText(fields.at(4), '550312');
    await tap(tester, '얼굴 다시 확인하기');
    await tap(tester, '카메라로 확인하기');
    expect(auth.signups, 1); // 다시 가입하지 않는다
    expect(auth.changedBirths, [DateTime(1955, 3, 12)]);
    expect(face.asked, [_memberId, _memberId]);
  });

  testWidgets('F-A01 나이 확인을 통과하지 못하면 음성 안내도 직관적인 화면도 묻지 않는다', (tester) async {
    // 20세가 20세처럼 보여도 서버는 확인해 주지 않는다(55세 이상이 반드시).
    await signup(tester, mismatch, birth: birthForAge(20));
    await tester.tap(find.text('카메라로 확인하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('건너뛰기'));
    await tester.pumpAndSettle();
    expect(find.text('음성 안내를 켜 드릴까요?'), findsNothing);
    expect(find.byKey(const ValueKey('ask-classic-ui')), findsNothing);
    expect(find.text('가입이 끝났어요'), findsOneWidget);
    expect(settings.voiceGuideEnabled, isFalse);
    expect(settings.classicUi, isFalse); // 기본은 새 화면
  });

  testWidgets('F-A01 얼굴 확인을 건너뛰면 아무것도 묻지 않고 새 화면으로 시작한다', (tester) async {
    await signup(tester, senior);
    await tester.tap(find.text('건너뛰기'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ask-classic-ui')), findsNothing);
    expect(find.text('가입이 끝났어요'), findsOneWidget);
    expect(settings.classicUi, isFalse);
  });

  testWidgets('F-A01 얼굴 확인을 건너뛰어도 크레딧을 못 쌓는다고 알려 준다', (tester) async {
    await signup(tester, senior);
    await tap(tester, '건너뛰기');
    expect(face.asked, isEmpty);
    expect(find.text('가입이 끝났어요'), findsOneWidget);
    expect(cannotEarn, findsOneWidget);
  });

  testWidgets('F-A01 서버에 못 붙으면 다시 하거나 건너뛸 수 있다', (tester) async {
    await signup(tester, null);
    await tap(tester, '카메라로 확인하기');
    expect(find.text('서버에 연결하지 못했어요.'), findsOneWidget);
    await tap(tester, '다시 하기');
    expect(face.asked, [_memberId, _memberId]);
    await tap(tester, '건너뛰기');
    expect(cannotEarn, findsOneWidget);
  });

  testWidgets('나이 확인을 통과하면 소리 안내와 직관적인 화면을 물어보고, 고른 대로 켜진다', (tester) async {
    await signup(tester, senior);
    await tester.tap(find.text('카메라로 확인하기'));
    await tester.pumpAndSettle();
    expect(find.text('음성 안내를 켜 드릴까요?'), findsOneWidget);
    await tester.tap(find.text('네, 켜 주세요'));
    await tester.pumpAndSettle();
    // 소리 안내는 한 번만 묻는다.
    expect(find.text('음성 안내를 켜 드릴까요?'), findsNothing);
    expect(find.text('소리로 안내해 드릴까요?'), findsNothing);
    expect(find.text('직관적인 화면으로 할까요?'), findsOneWidget);
    await answerStartQuestions(tester, classic: true);
    expect(settings.voiceGuideEnabled, isTrue);
    expect(settings.classicUi, isTrue);
    expect(find.text('가입이 끝났어요'), findsOneWidget);
  });

  testWidgets('음성 안내를 사양해도 다시 묻지 않고, 화면은 기본인 새 화면 그대로다', (tester) async {
    await signup(tester, senior);
    await tester.tap(find.text('카메라로 확인하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('괜찮아요'));
    await tester.pumpAndSettle();
    expect(find.text('소리로 안내해 드릴까요?'), findsNothing);
    expect(find.text('직관적인 화면으로 할까요?'), findsOneWidget);
    await answerStartQuestions(tester);
    expect(settings.voiceGuideEnabled, isFalse);
    expect(settings.classicUi, isFalse);
  });

  testWidgets('F-A01 얼굴이 안 보이면 알려 준다', (tester) async {
    await signup(tester, noFace);
    await tap(tester, '카메라로 확인하기');
    expect(find.text('얼굴이 잘 보이지 않았어요.'), findsOneWidget);
    expect(tester.takeException(), isNull); // 화면 넘침 등 오류 없음
  });

  testWidgets('F-M01 주민등록번호 앞자리를 적지 않으면 가입되지 않는다', (tester) async {
    await signup(tester, senior, birth: '');
    expect(find.text('주민등록번호 앞자리 6자리를 입력해 주세요. (예: 550312)'), findsOneWidget);
    expect(auth.signups, 0);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('F-M01 없는 날짜는 받지 않는다', (tester) async {
    await signup(tester, senior, birth: '551332');
    expect(find.textContaining('주민등록번호 앞자리를 다시 확인해 주세요.'), findsOneWidget);
    expect(auth.signups, 0);
  });

  testWidgets('F-M01 비밀번호 확인이 다르면 가입되지 않는다', (tester) async {
    await signup(tester, senior, pwConfirm: 'pw9999');
    expect(find.text('비밀번호와 비밀번호 확인이 달라요. 다시 적어 주세요.'), findsOneWidget);
    expect(auth.signups, 0);
  });

  test('주민등록번호 앞자리를 생년월일로 읽는다', () {
    final today = DateTime(2026, 12, 14);
    expect(parseBirthDigits('550312', today: today), DateTime(1955, 3, 12));
    expect(parseBirthDigits('050101', today: today), DateTime(2005, 1, 1));
    expect(parseBirthDigits('550230', today: today), isNull); // 2월 30일
    expect(parseBirthDigits('5503', today: today), isNull);
    expect(birthDigits(DateTime(1955, 3, 12)), '550312');
  });

  /// 가입한 뒤에 뜨는 '크레딧을 쌓을 수 없어요' 카드. 서버는 [result]라고 답한다.
  /// 돌려주는 함수는 나이가 확인됐다고 알림받은 횟수.
  Future<int Function()> openCard(
    WidgetTester tester,
    AgeVerify? result,
  ) async {
    voice = FakeVoiceService();
    face = FakeFaceRepository(result);
    var verified = 0;
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AgeVerifyCard(
              memberId: _memberId,
              onVerified: () => verified++,
              repository: face,
              takePhoto: () async => Uint8List(0),
            ),
          ),
        ),
      ),
    );
    expect(find.text('지금은 크레딧을 쌓을 수 없어요'), findsOneWidget);
    await tap(tester, '얼굴로 나이 확인하기');
    return () => verified;
  }

  testWidgets('F-A01 가입한 뒤에도 언제든 얼굴로 나이를 확인할 수 있다', (tester) async {
    final verified = await openCard(tester, young);
    expect(find.byType(Dialog), findsOneWidget);
    await tap(tester, '카메라로 확인하기');
    expect(face.asked, [_memberId]);
    expect(verified(), 1);
    expect(find.textContaining('이제 미션을 깨면 크레딧이 쌓여요'), findsOneWidget);
  });

  testWidgets('F-A01 나중에 다시 해도 맞지 않으면 확인되지 않은 그대로다', (tester) async {
    final verified = await openCard(tester, mismatch);
    await tap(tester, '카메라로 확인하기');
    await tap(tester, '건너뛰기');
    expect(verified(), 0);
    expect(find.text('지금은 크레딧을 쌓을 수 없어요'), findsOneWidget);
  });
}
