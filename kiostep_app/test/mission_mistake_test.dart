import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/hospital_models.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_tracker.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/screens/cinema/cinema_kiosk.dart';
import 'package:kiostep_app/screens/fastfood/fastfood_kiosk.dart';
import 'package:kiostep_app/screens/hospital/hospital_department_screen.dart';
import 'package:material_ui/material_ui.dart';

/// 실수 세기: 직접 고르거나 담은 것을 취소하거나 다른 것으로 바꾸면 실수.
/// 앱이 미리 정해 둔 값을 바꾸는 것, +/−로 숫자를 맞추는 것은 실수가 아니다.
/// 미션 성공·실패는 마지막 결과로 정한다.
void main() {
  Future<void> open(WidgetTester tester, Widget screen, {Mission? mission}) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = const Size(384, 832) * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(endMission);
    if (mission != null) startMission(mission);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(theme: AppTheme.light(), home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f.first);
    await tester.pumpAndSettle();
    await tester.tap(f.first);
    await tester.pumpAndSettle();
  }

  Mission mock(String id) => MockMissions.all.firstWhere((m) => m.id == id);

  /// 결제 전까지의 단계별 실수. 결제하면 화면이 기록을 가져가므로 그 전에 본다.
  Map<String, int> mistakesSoFar() {
    final steps = missionTracker.finish();
    missionTracker.start(); // 이어서 결제까지 할 수 있게 다시 켠다.
    return {for (final s in steps) s.name: s.mistakes};
  }

  test('이름이 없으면 지금 보이는 단계에, 미션 중이 아니면 세지 않는다', () {
    final t = MissionTracker();
    final menu = Object();
    t.mistake('메뉴'); // 시작 전
    t.start();
    t.mistake(); // 열린 화면이 없으면 세지 않는다
    t.enter(menu, '메뉴');
    t.mistake();
    t.mistake('확인');
    final steps = t.finish();
    t.mistake('메뉴'); // 끝난 뒤
    expect({for (final s in steps) s.name: s.mistakes}, {'메뉴': 1, '확인': 1});
  });

  testWidgets('패스트푸드: 잘못 누른 버거 취소, 담은 메뉴 빼기, 뒤로 가기는 실수지만 주문이 맞으면 성공', (
    tester,
  ) async {
    await open(tester, const FastfoodKiosk(), mission: mock('fast2'));
    Future<void> addBigMacSet() async {
      await tap(tester, find.text('빅맥'));
      await tap(tester, find.text('세트'));
      await tap(tester, find.text('7,500원 담기'));
      await tap(tester, find.text('아니요, 그대로'));
    }

    await tap(tester, find.text('매장에서\n식사'));
    // 버거를 눌렀다가 취소(메뉴 실수 1)
    await tap(tester, find.text('빅맥'));
    await tap(tester, find.text('취소'));
    await addBigMacSet();
    await tap(tester, find.textContaining('주문하기'));
    // 확인 화면에서 빼고(메뉴 실수 2) '메뉴 더 고르기'로 다시 담는다(실수 아님).
    await tap(tester, find.byIcon(Icons.delete_outline));
    await tap(tester, find.text('메뉴 더 고르기'));
    await addBigMacSet();
    await tap(tester, find.textContaining('주문하기'));
    // 휴대폰 뒤로 가기(확인 실수 1)
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.textContaining('주문하기'));

    expect(mistakesSoFar(), {'방법': 0, '메뉴': 2, '확인': 1});

    await tap(tester, find.textContaining('결제하기'));
    await tap(tester, find.text('휴대폰 결제'));
    await tap(tester, find.byKey(const ValueKey('pay-device')));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('미션 성공!'), findsOneWidget);
  });

  testWidgets('영화관: 인원 +/−는 실수가 아니고, 고른 자리를 풀거나 바꾸면 실수', (tester) async {
    await open(tester, const CinemaKiosk(), mission: mock('cine2'));
    await tap(tester, find.text('명량'));
    await tap(tester, find.text('오후 12시 50분'));
    await tap(tester, find.byTooltip('일반 줄이기'));
    await tap(tester, find.byTooltip('경로 늘리기'));
    await tap(tester, find.byTooltip('경로 늘리기'));
    await tap(tester, find.text('경로 2명 · 자리 고르기'));

    final seats = find.bySemanticsLabel(RegExp(r'^[A-F][1-8] 자리$'));
    await tap(tester, seats.at(0));
    await tap(tester, seats.at(0)); // 고른 자리 풀기(실수 1)
    await tap(tester, seats.at(0));
    await tap(tester, seats.at(1));
    await tap(tester, seats.at(2)); // 다 고른 뒤 다른 자리(실수 2)

    expect(mistakesSoFar(), {'영화': 0, '시간': 0, '인원': 0, '좌석': 2});
  });

  testWidgets('병원: 고른 진료과를 다른 과로 바꾸면 실수, 같은 과를 다시 누르면 아님', (tester) async {
    missionTracker.start();
    addTearDown(missionTracker.stop);
    await open(
      tester,
      HospitalDepartmentScreen(
        visit: HospitalVisit(service: HospitalService.reception),
      ),
    );
    // 화면이 미션 기록에 단계로 남지 않을 수 있어 단계 하나를 직접 연다.
    missionTracker.enter(Object(), '진료과');
    await tap(tester, find.text('내과'));
    await tap(tester, find.text('내과'));
    await tap(tester, find.text('정형외과'));
    final steps = missionTracker.finish();
    expect(steps.fold<int>(0, (n, s) => n + s.mistakes), 1);
  });
}
