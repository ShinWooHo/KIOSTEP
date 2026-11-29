import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_tracker.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/train/train_kiosk.dart' show dateText;
import 'package:material_ui/material_ui.dart' show Draggable;

/// 기차 미션: 승차권이 나올 때 채점하고, 틀린 단계는 실수로 센다.
void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  test('채점에서 틀린 단계는 그 단계의 실수로 더한다', () {
    final t = MissionTracker()..start();
    t.enter(Object(), '인원');
    final steps = t.finish(wrongSteps: ['인원', '날짜']);
    expect({for (final s in steps) s.name: s.mistakes}, {'인원': 1, '날짜': 1});
  });

  testWidgets('미션대로 표를 사면 승차권 화면에 미션 성공이 나온다', (tester) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(endMission);
    await tester.pumpWidget(KioStepApp(settings: AppSettings()));

    await tap(tester, '시작하기');
    await tap(tester, '로그인 없이 둘러보기');
    await tap(tester, '기차');
    await tap(tester, '미션하기');
    await tap(tester, '서울에서 대전까지');
    await tap(tester, '버튼으로 하기');
    expect(currentMission.value?.id, 'train1');

    await tap(tester, '승차권 사기');
    await tap(tester, '대전');
    await tap(tester, '대전역으로 · 확인');

    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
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
    await tester.timedDragFrom(card, slot - card, const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tap(tester, '카드 뺐어요 · 승차권 받기');

    expect(find.text('🎉 미션 성공!'), findsOneWidget);
    expect(find.text('미션대로 표를 샀어요.'), findsOneWidget);
    expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}