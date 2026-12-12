import 'dart:async';
import 'dart:math';
import 'dart:ui' show Offset, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/classic/screens/common/home_screen.dart'
    as classic;
import 'package:kiostep_app/screens/common/home_screen.dart';
import 'package:kiostep_app/screens/common/settings_screen.dart';
import 'package:kiostep_app/widgets/notebook_paper.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, MediaQuery, TextScaler;

/// 업종과 서버 실패 시 대체 미션 번호를 순서대로 지정한다.
class _FixedRandom implements Random {
  _FixedRandom(this.picks);
  final List<int> picks;

  @override
  bool nextBool() => throw UnsupportedError('nextBool');

  @override
  int nextInt(int max) => picks.removeAt(0);

  @override
  double nextDouble() => 0;
}

class _DelayedMissions extends MissionRepository {
  final next = Completer<Mission?>();
  int calls = 0;

  @override
  Future<List<MissionRecord>> fetchResults(int memberId) async => [];

  @override
  Future<Mission?> generateMission(
    BusinessType type, {
    bool daily = false,
  }) async {
    calls++;
    return calls == 1 ? MockMissions.of(type).first : await next.future;
  }
}

void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  /// [memberId]마다 오늘의 미션을 따로 기억하므로 테스트마다 다른 회원으로 연다.
  Future<void> openHome(
    WidgetTester tester,
    int memberId,
    Random random, {
    bool verified = false,
    bool expired = false,
    Size size = const Size(1080, 2400),
    double scale = 1,
    bool reduceMotion = false,
    MissionRepository? repository,
  }) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    AuthRepository.current = Member(
      memberId: memberId,
      loginId: 'tester$memberId',
      name: '김연습',
      ageVerified: verified,
      ageVerifyExpired: expired,
    );
    addTearDown(() {
      AuthRepository.current = null;
      endMission();
    });
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings()..setTextScale(scale),
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
          home: HomeScreen(random: random, missionRepository: repository),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('오늘의 미션: 기차가 나오면 기차 미션으로 시작한다', (tester) async {
    await openHome(tester, 101, _FixedRandom([1, 0, 1, 0]));
    expect(find.text('🚆 기차'), findsOneWidget);
    expect(find.text('서울에서 대전까지'), findsOneWidget);

    // 새 미션을 받으면 방금 것과 다른 기차 미션이 나온다.
    await tap(tester, '새 미션 받기');
    expect(find.text('부부 여행'), findsOneWidget);

    await tap(tester, '도전하기');
    expect(currentMission.value?.id, 'train2');
    expect(find.text('승차권 사기'), findsOneWidget); // 기차 키오스크 첫 화면
    expect(tester.takeException(), isNull);
  });

  testWidgets('오늘의 미션: 카페가 나오면 서버가 없을 때 정해 둔 카페 미션', (tester) async {
    await openHome(tester, 102, _FixedRandom([0, 0]));
    expect(find.text('☕ 메가MGC커피'), findsOneWidget);
    expect(find.text('아메리카노 한 잔'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('과제를 기다리는 동안 원래 장을 유지하고, 중복 응답이면 다른 과제로 한 장만 넘긴다', (
    tester,
  ) async {
    final repository = _DelayedMissions();
    await openHome(
      tester,
      107,
      _FixedRandom([1, 1, 0]),
      repository: repository,
    );
    final book = find.byType(NotebookPaper);
    expect(
      find.descendant(of: book, matching: find.text('키오스크 연습')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(TornMenuPaper),
        matching: find.text('키오스크 연습'),
      ),
      findsOneWidget,
    );
    final ad = tester.getCenter(find.text('광고'));
    final reroll = find.text('새 미션 받기');
    await tester.tap(reroll);
    await tester.pump();
    await tester.tap(reroll, warnIfMissed: false);
    expect(repository.calls, 2);
    expect(find.text('서울에서 대전까지'), findsOneWidget);
    repository.next.complete(MockMissions.of(BusinessType.train).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(find.text('서울에서 대전까지'), findsOneWidget);
    expect(find.text('부부 여행'), findsOneWidget);
    expect(tester.getCenter(find.text('광고')), ad);
    await tester.pumpAndSettle();
    expect(find.text('서울에서 대전까지'), findsNothing);
    expect(find.text('부부 여행'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('모션 줄이기에서는 이전 장을 겹치지 않고 새 미션을 표시한다', (tester) async {
    final repository = _DelayedMissions();
    await openHome(
      tester,
      108,
      _FixedRandom([1, 1]),
      repository: repository,
      reduceMotion: true,
    );
    await tester.tap(find.text('새 미션 받기'));
    await tester.pump();
    repository.next.complete(MockMissions.of(BusinessType.train)[1]);
    await tester.pump();
    await tester.pump();
    expect(find.text('서울에서 대전까지'), findsNothing);
    expect(find.text('부부 여행'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('병원 오늘의 미션은 서버 없이 시작할 수 있다', (tester) async {
    await openHome(tester, 103, _FixedRandom([2]));
    expect(find.text('🏥 병원'), findsOneWidget);
    await tap(tester, '도전하기');
    expect(currentMission.value?.hospitalGoal, isNotNull);
    expect(find.text('외래 무인창구'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('큰 글씨 홈의 광고는 고정되고 상점을 누를 때 적립 안내를 보여 준다', (tester) async {
    await openHome(
      tester,
      104,
      _FixedRandom([2]),
      size: const Size(640, 1280),
      scale: 1.4,
    );
    expect(find.text('지금은 크레딧을 쌓을 수 없어요'), findsNothing);
    final ad = find.text('광고');
    final position = tester.getCenter(ad);
    await tester.ensureVisible(find.text('공항'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(ad), position);
    await tap(tester, '메뉴');
    await tap(tester, '크레딧샵');
    expect(find.text('지금은 크레딧을 쌓을 수 없어요'), findsOneWidget);
    await tap(tester, '돌아가기');
    expect(find.text('크레딧샵 이용 안내'), findsNothing);
    await tap(tester, '메뉴');
    expect(find.text('0 크레딧'), findsOneWidget);
    await tap(tester, '크레딧샵');
    await tap(tester, '상점 둘러보기');
    expect(find.text('크레딧샵'), findsOneWidget);
    expect(find.text('크레딧샵 이용 안내'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('작은 회원 홈에서 메뉴를 닫거나 설정에 다녀와도 같은 미션이 남는다', (tester) async {
    await openHome(
      tester, 107, _FixedRandom([1, 0]),
      size: const Size(640, 1280), scale: 1.4,
    );
    final home = tester.state(find.byType(HomeScreen));
    expect(tester.getCenter(find.text('키오스텝')).dx, closeTo(160, 1));
    await tap(tester, '메뉴');
    await tester.tapAt(const Offset(316, 300));
    await tester.pumpAndSettle();
    expect(find.text('환경설정'), findsNothing);

    await tap(tester, '메뉴');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('환경설정'), findsNothing);

    await tap(tester, '메뉴');
    await tester.tap(find.text('환경설정'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(SettingsScreen), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('환경설정'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(HomeScreen)), same(home));
    expect(find.text('서울에서 대전까지'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('나이 확인이 만료된 회원은 상점에서 다시 확인할 수 있다', (tester) async {
    await openHome(tester, 105, _FixedRandom([2]), expired: true);
    expect(find.text('나이를 다시 확인해 주세요'), findsNothing);
    await tap(tester, '메뉴');
    await tap(tester, '크레딧샵');
    expect(find.text('나이를 다시 확인해 주세요'), findsOneWidget);
    await tap(tester, '얼굴로 다시 확인하기');
    expect(find.text('카메라로 확인하기'), findsOneWidget);
    await tap(tester, '건너뛰기');
    expect(find.text('상점 둘러보기'), findsOneWidget);
  });

  testWidgets('나이 확인이 유효한 회원은 바로 크레딧샵으로 간다', (tester) async {
    await openHome(tester, 106, _FixedRandom([2]), verified: true);
    await tap(tester, '메뉴');
    await tap(tester, '크레딧샵');
    expect(find.text('크레딧샵 이용 안내'), findsNothing);
    expect(find.text('크레딧샵'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('화면 모양을 바꿔도 오늘의 미션은 그대로다', (tester) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(() => AppSettings.classicNow = false);
    AuthRepository.current = Member(
      memberId: 130,
      loginId: 'tester130',
      name: '김연습',
    );
    addTearDown(() {
      AuthRepository.current = null;
      endMission();
    });
    final missions = _DelayedMissions();
    final settings = AppSettings();
    await tester.pumpWidget(
      AppSettingsScope(
        settings: settings,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: HomeScreen(
            random: _FixedRandom([1, 0, 1, 0]),
            missionRepository: missions,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('서울에서 대전까지'), findsOneWidget);
    expect(missions.calls, 1);

    // 직관적인 화면으로 바꿔도 새로 뽑지 않고 같은 미션을 보여 준다.
    settings.setClassicUi(true);
    await tester.pumpAndSettle();
    expect(find.byType(classic.HomeScreen), findsOneWidget);
    expect(find.text('서울에서 대전까지'), findsOneWidget);
    expect(missions.calls, 1);

    // 다시 새 화면으로 돌아와도 같다.
    settings.setClassicUi(false);
    await tester.pumpAndSettle();
    expect(find.byType(classic.HomeScreen), findsNothing);
    expect(find.text('서울에서 대전까지'), findsOneWidget);
    expect(missions.calls, 1);
    expect(tester.takeException(), isNull);
  });
}
