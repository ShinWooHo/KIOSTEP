import 'dart:math';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart'
    show FlutterError, FlutterErrorDetails, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/common/home_screen.dart';
import 'package:kiostep_app/screens/train/train_kiosk.dart' show dateText;
import 'package:material_ui/material_ui.dart' show Draggable, MaterialApp;

/// 작은 휴대폰(가로 384dp, 갤럭시 A16)에서 화면이 넘치지 않고,
/// 미션 중에도 눌러야 할 단추가 보이는지 본다. 글씨 크기는 앱 기본값(크게, 1.2배)이다.
const smallPhone = Size(768, 1664); // 384 x 832 dp
const double screenHeight = 832;

class _FixedRandom implements Random {
  _FixedRandom({required this.cafe});

  final bool cafe;

  @override
  bool nextBool() => cafe;

  @override
  int nextInt(int max) => 0;

  @override
  double nextDouble() => 0;
}

/// 서버가 만든 것처럼 글이 길고 제한 시간이 있는 기차 미션. 표는 내일 대전 가는 빠른 열차다.
const longTrainMission = Mission(
  id: 'ai-train-test',
  type: BusinessType.train,
  title: '내일 대전 가는 빠른 열차',
  goal: '내일 대전 가는 오전 11시 전에 떠나는 빠른 열차 표를 어른 1명 · 어린이 1명으로 사세요.',
  level: MissionLevel.hard,
  timeLimitSec: 300,
  steps: ['대전 가는 표', '내일 출발', '어른 1명 · 어린이 1명', '빠른 열차', '오전 11시 전에 출발'],
  hints: ['처음 화면에서 "승차권 사기"를 누르세요.'],
  credit: 100,
  trainGoal: TrainMissionGoal(
    arrival: '대전',
    dayOffset: 1,
    adults: 1,
    kind: TrainKind.fast,
  ),
);

void main() {
  final problems = <String>[];
  var where = '';

  /// 화면을 돌아다니는 동안 난 그리기 오류(넘침 등)를 모은 뒤 한꺼번에 본다.
  /// 어느 화면의 어느 줄에서 났는지 함께 적는다.
  Future<void> scan(Future<void> Function() body) async {
    problems.clear();
    final oldHandler = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final first = details.exceptionAsString().split('\n').first;
      final at = RegExp(r'lib/[\w/]+\.dart:\d+')
              .firstMatch(details.toString())
              ?.group(0) ??
          '?';
      problems.add('[$where] $first ($at)');
    };
    try {
      await body();
    } finally {
      FlutterError.onError = oldHandler;
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
    where = text;
  }

  void prepare(WidgetTester tester) {
    voice = FakeVoiceService();
    tester.view.physicalSize = smallPhone;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(() {
      AuthRepository.current = null;
      endMission();
    });
  }

  testWidgets('작은 휴대폰: 홈의 오늘의 미션 카드가 넘치지 않는다', (tester) async {
    prepare(tester);
    await scan(() async {
      for (final (id, cafe) in [(901, true), (902, false)]) {
        where = cafe ? '홈(카페 미션)' : '홈(기차 미션)';
        AuthRepository.current = Member(
          memberId: id,
          loginId: 'small$id',
          name: '김연습',
        );
        await tester.pumpWidget(
          AppSettingsScope(
            key: ValueKey(id),
            settings: AppSettings(),
            child: MaterialApp(
              theme: AppTheme.light(),
              home: HomeScreen(random: _FixedRandom(cafe: cafe)),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }
    });
  });

  testWidgets('작은 휴대폰: 긴 기차 미션 중에도 화면이 넘치지 않고 달력을 끝까지 내릴 수 있다', (tester) async {
    prepare(tester);
    await scan(() async {
      where = '시작';
      await tester.pumpWidget(KioStepApp(settings: AppSettings()));
      await tap(tester, '시작하기');
      await tap(tester, '로그인 없이 둘러보기');
      await tap(tester, '기차');
      await tap(tester, '미션하기');
      await tap(tester, '서울에서 대전까지');
      await tap(tester, '버튼으로 하기');
      // 여기서부터 글이 긴 미션으로 바꿔 미션 배너가 가장 클 때를 본다.
      startMission(longTrainMission, inputMode: InputMode.touch);
      await tester.pumpAndSettle();
      where = '기차 첫 화면';

      // 긴 미션은 두 줄만 보이고, 누르면 펼쳐지고 다시 누르면 접힌다.
      expect(find.text('눌러서 모두 보기'), findsOneWidget);
      await tap(tester, '눌러서 모두 보기');
      expect(find.text('접기'), findsOneWidget);
      await tap(tester, '접기');

      // 배너가 있어도 눌러야 할 단추가 화면을 내리지 않고 보인다.
      expect(
        tester.getRect(find.text('승차권 사기')).bottom,
        lessThan(screenHeight),
      );
      await tap(tester, '승차권 사기');
      await tap(tester, '대전');
      await tap(tester, '대전역으로 · 확인');

      // 달력의 마지막 줄(이달 말일)까지 화면을 내려서 누를 수 있다.
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0);
      await tap(tester, '${endOfMonth.day}');
      expect(find.text('${dateText(endOfMonth)} · 확인'), findsOneWidget);

      await tap(tester, '내일');
      await tap(tester, '${dateText(tomorrow)} · 확인');
      await tap(tester, '빠른 열차');
      await tap(tester, '빠른 열차 · 확인');
      await tap(tester, '모두 1명 · 확인');
      await tap(tester, '일반실');
      await tap(tester, 'KTX 101 · 일반실 · 확인');
      await tap(tester, '카드');
      final card = tester.getCenter(find.byType(Draggable<String>));
      final slot = tester.getCenter(find.text('카드 넣는 곳'));
      await tester.timedDragFrom(
        card,
        slot - card,
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();
      await tap(tester, '카드 뺐어요 · 승차권 받기');
      expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    });
  });

  testWidgets('작은 휴대폰: 카페 미션 중에도 매장/포장 단추가 한 화면에 보인다', (tester) async {
    prepare(tester);
    await scan(() async {
      where = '시작';
      await tester.pumpWidget(KioStepApp(settings: AppSettings()));
      await tap(tester, '시작하기');
      await tap(tester, '로그인 없이 둘러보기');
      await tap(tester, '카페');
      await tap(tester, '미션하기');
      await tap(tester, '아메리카노 한 잔');
      await tap(tester, '버튼으로 하기');
      where = '카페 첫 화면';

      // 화면을 내리지 않아도 두 단추의 글씨까지 보인다.
      for (final label in ['매장에서\n먹어요', '포장해\n갈게요']) {
        expect(
          tester.getRect(find.text(label)).bottom,
          lessThan(screenHeight),
          reason: '"${label.replaceAll('\n', ' ')}" 단추가 화면 아래로 밀렸다',
        );
      }
      await tap(tester, '매장에서\n먹어요');
      await tap(tester, '아메리카노');
      await tap(tester, '따뜻하게');
    });
  });
}
