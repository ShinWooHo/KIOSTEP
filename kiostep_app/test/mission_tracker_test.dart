import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/mission_tracker.dart';
import 'package:kiostep_app/widgets/kiosk_scaffold.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('단계마다 머문 시간, 누름, 음성, 뒤로 가기를 센다', () {
    var now = DateTime(2026, 12, 1, 10);
    void wait(int sec) => now = now.add(Duration(seconds: sec));
    final t = MissionTracker(clock: () => now);
    final dining = Object(), menu = Object(), cart = Object(), cart2 = Object();

    t.start();
    t.enter(dining, '방법');
    wait(3);
    t.touch(dining);
    t.enter(menu, '메뉴');
    wait(10);
    t.voice(menu, ok: false);
    t.voice(menu, ok: true);
    t.enter(cart, '확인');
    wait(2);
    t.leave(cart); // 뒤로 가기: '확인' 단계 실수
    wait(5); // 메뉴로 돌아와 5초 더
    t.enter(cart2, '확인');
    wait(4);
    final steps = t.finish();

    expect(steps.map((s) => s.name), ['방법', '메뉴', '확인']);
    expect(steps.map((s) => s.durationMs), [3000, 15000, 6000]);
    expect(steps[0].touches, 1);
    expect([steps[1].voiceTry, steps[1].voiceOk], [2, 1]);
    expect(steps[2].mistakes, 1);
    expect(steps[2].toJson()['mistakeCount'], 1);
  });

  test('미션 중이 아니거나 채점이 끝난 뒤에는 세지 않는다', () {
    final t = MissionTracker();
    final screen = Object();
    t.enter(screen, '메뉴'); // 시작 전
    expect(t.finish(), isEmpty);

    t.start();
    t.enter(screen, '메뉴');
    final steps = t.finish();
    t.touch(screen);
    t.leave(screen);
    expect(steps.single.touches, 0);
    expect(steps.single.mistakes, 0);
  });

  testWidgets('KioskScaffold: 단계 화면을 열고, 누르고, 뒤로 가면 기록된다', (tester) async {
    voice = FakeVoiceService();
    final nav = GlobalKey<NavigatorState>();
    Widget screen(int step) => KioskScaffold(
      title: '연습',
      guide: '안내',
      step: step,
      totalSteps: 2,
      stepLabels: const ['방법', '메뉴'],
      body: Center(child: Text('화면 $step')),
    );
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(navigatorKey: nav, home: screen(1)),
      ),
    );

    missionTracker.start();
    nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => screen(2)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('화면 2'));
    await tester.tap(find.text('화면 2'));
    nav.currentState!.pop(); // 뒤로 가기
    await tester.pumpAndSettle();
    final steps = missionTracker.finish();
    missionTracker.stop();

    // 첫 화면은 미션 시작 전에 열려서 기록되지 않는다.
    expect(steps.map((s) => s.name), ['메뉴']);
    expect(steps.single.touches, 2);
    expect(steps.single.mistakes, 1);
  });
}