import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_match.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/cafe_kiosk_layout.dart';
import 'package:kiostep_app/data/hospital_models.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/cafe/cafe_dining_screen.dart';
import 'package:kiostep_app/screens/hospital/hospital_home_screen.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Widget;

/// 마이크를 누르면 정해 둔 말을 들은 것으로 한다.
class _SpeakingVoice extends FakeVoiceService {
  String? next;

  @override
  Future<String?> listen({void Function(String)? onPartial}) async => next;
}

const _walkInEye = Mission(
  id: 'hospital-walkin-eye',
  type: BusinessType.hospital,
  level: MissionLevel.easy,
  title: '안과 당일 접수',
  goal: '안과에 진료를 접수하고 대기 번호를 확인하세요.',
  hospitalGoal: HospitalMissionGoal(
    HospitalService.reception,
    departmentId: 'eye',
  ),
);

void main() {
  group('말을 화면 선택으로 바꾸기', () {
    test('번호를 부르면 숫자 글자가 된다', () {
      expect(VoiceMatch.digits('550312'), '550312');
      expect(VoiceMatch.digits('오오공삼일이'), '550312');
      expect(VoiceMatch.digits('5 5 0 3 1 2'), '550312');
      expect(VoiceMatch.digits('일이삼사'), '1234');
      // 숫자로 읽히는 글자가 섞인 보통 말은 번호로 보지 않는다.
      expect(VoiceMatch.digits('생년월일'), '');
      expect(VoiceMatch.digits('확인'), '');
    });

    test('수량과 가장 긴 이름을 찾는다', () {
      expect(VoiceMatch.quantity('차가운 아메리카노 두 잔'), 2);
      expect(VoiceMatch.quantity('쿠키 3개 주세요'), 3);
      expect(VoiceMatch.quantity('아메리카노 주세요'), isNull);
      const names = ['라떼', '카페라떼', '바닐라 라떼', '아메리카노'];
      expect(VoiceMatch.bestName('아이스 카페라떼 한 잔', names), 1);
      expect(VoiceMatch.bestName('바닐라라떼요', names), 2);
      expect(VoiceMatch.bestName('녹차 주세요', names), -1);
    });
  });

  group('병원 미션 채점', () {
    HospitalVisit visit(String birth) =>
        HospitalVisit(service: HospitalService.reception)
          ..birth = birth
          ..phoneTail = '1234'
          ..department = const Department(
            id: 'eye',
            name: '안과',
            emoji: '👁️',
            waiting: 4,
          );

    test('가입할 때 적은 출생연도로 시작하는 생년월일을 눌러야 성공이다', () {
      final ok = gradeHospitalMission(
        _walkInEye,
        visit('550312'),
        20,
        birthYear: 1955,
      )!;
      expect(ok.success, isTrue);

      final wrong = gradeHospitalMission(
        _walkInEye,
        visit('600101'),
        20,
        birthYear: 1955,
      )!;
      expect(wrong.success, isFalse);
      expect(wrong.reasons.single, contains('1955년생'));
      expect(wrong.wrongSteps, ['환자 확인']);
    });

    test('로그인 없이 둘러볼 때는 생년월일을 보지 않는다', () {
      expect(gradeHospitalMission(_walkInEye, visit('010101'), 20)!.success, isTrue);
    });

    test('서버가 만든 병원 미션을 앱의 미션으로 바꾼다', () {
      final m = generatedHospitalMissionFromJson({
        'id': 'ai-hospital-179600000012',
        'businessType': 'hospital',
        'title': '안과 당일 접수',
        'situation': '예약 없이 병원에 왔어요.',
        'goal': '안과에 진료를 접수하고 대기 번호를 확인하세요.',
        'level': 'easy',
        'timeLimitSec': null,
        'hints': ['‘진료 접수’를 누르세요.'],
        'credit': 100,
        'hospital': {
          'service': 'reception',
          'reserved': false,
          'departmentId': 'eye',
          'texts': ['진료 접수 누르기', '본인 확인하기', '안과 고르기'],
        },
      });
      expect(m.type, BusinessType.hospital);
      expect(m.credit, 100);
      expect(m.steps, hasLength(3));
      expect(m.hospitalGoal!.service, HospitalService.reception);
      expect(m.hospitalGoal!.departmentId, 'eye');
      expect(m.hospitalGoal!.reserved, isFalse);
    });
  });

  group('말로 하기', () {
    late _SpeakingVoice speaking;

    Future<void> open(WidgetTester tester, Widget screen) async {
      speaking = _SpeakingVoice();
      voice = speaking;
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(() {
        AuthRepository.current = null;
        endMission();
      });
      await tester.pumpWidget(
        AppSettingsScope(
          settings: AppSettings(),
          child: MaterialApp(theme: AppTheme.light(), home: screen),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> say(WidgetTester tester, String words) async {
      speaking.next = words;
      await tester.tap(find.byTooltip('말로 하기'));
      await tester.pumpAndSettle();
    }

    testWidgets('병원: 말로 업무를 고르고 번호를 불러 본인 확인을 한다', (tester) async {
      await open(tester, const HospitalHomeScreen());
      await say(tester, '진료 접수 할게요');
      expect(find.text('환자 확인'), findsWidgets);

      // 생년월일 여섯 자리와 휴대폰 뒤 네 자리를 부르면 다 눌린다.
      await say(tester, '오오공삼일이');
      await say(tester, '1234');
      await say(tester, '확인');
      expect(find.text('진료과 선택'), findsWidgets);

      await say(tester, '안과요');
      await say(tester, '접수할게요');
      expect(find.text('접수 완료'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('카페: "포장이요"라고 하면 메뉴 화면으로 넘어간다', (tester) async {
      await open(tester, const CafeDiningScreen(brand: CafeBrand.mega));
      await say(tester, '포장이요');
      expect(find.text('드시고 가세요, 가져가세요?'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
