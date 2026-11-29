import 'dart:math';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/screens/common/home_screen.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

/// 결과를 정해 둔 주사위. nextBool이 true면 카페, false면 기차.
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

void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  /// [memberId]마다 오늘의 미션을 따로 기억하므로 테스트마다 다른 회원으로 연다.
  Future<void> openHome(WidgetTester tester, int memberId, Random random) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    AuthRepository.current = Member(
      memberId: memberId,
      loginId: 'tester$memberId',
      name: '김연습',
    );
    addTearDown(() {
      AuthRepository.current = null;
      endMission();
    });
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: HomeScreen(random: random),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('오늘의 미션: 기차가 나오면 기차 미션으로 시작한다', (tester) async {
    await openHome(tester, 101, _FixedRandom(cafe: false));
    expect(find.text('🚆 기차'), findsOneWidget);
    expect(find.text('서울에서 대전까지'), findsOneWidget);

    // 새 미션을 받으면 방금 것과 다른 기차 미션이 나온다.
    await tap(tester, '새 미션 받기');
    expect(find.text('부부 여행'), findsOneWidget);

    await tap(tester, '도전하기');
    await tap(tester, '버튼으로 하기');
    expect(currentMission.value?.id, 'train2');
    expect(find.text('승차권 사기'), findsOneWidget); // 기차 키오스크 첫 화면
    expect(tester.takeException(), isNull);
  });

  testWidgets('오늘의 미션: 카페가 나오면 서버가 없을 때 정해 둔 카페 미션', (tester) async {
    await openHome(tester, 102, _FixedRandom(cafe: true));
    expect(find.text('☕ 메가MGC커피'), findsOneWidget); // 카페 미션은 어느 카페인지 보여 준다
    expect(find.text('아메리카노 한 잔'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}