import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/train_kiosk_layout.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/train/train_kiosk.dart' show dateText;
import 'package:material_ui/material_ui.dart' show Draggable;

/// 기차 발매기의 '지금 계신 곳'(출발역): 연습마다 바뀌고, 미션이면 미션의 출발역이다.
void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> openTrain(WidgetTester tester, {Mission? mission}) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(endMission);
    await tester.pumpWidget(KioStepApp(settings: AppSettings()));
    await tap(tester, '시작하기');
    await tap(tester, '로그인 없이 둘러보기');
    await tap(tester, '기차');
    if (mission != null) startMission(mission, inputMode: InputMode.touch);
    await tap(tester, '연습하기');
  }

  tearDown(() => TrainPracticeStation.pinned = null);

  test('연습 출발역은 바로 전과 다른 역이 나오고, 정해 둔 역이 모두 나올 수 있다', () {
    final seen = <String>{};
    String? last;
    for (var i = 0; i < 200; i++) {
      final name = TrainPracticeStation.next();
      expect(name, isNot(last));
      expect(TrainPracticeStation.names, contains(name));
      seen.add(name);
      last = name;
    }
    expect(seen, TrainPracticeStation.names.toSet());
  });

  testWidgets('연습: 뽑힌 역이 지금 계신 곳이 되고, 도착역 목록에서 빠진다', (tester) async {
    TrainPracticeStation.pinned = '부산';
    await openTrain(tester);
    expect(find.text('부산역'), findsOneWidget);

    await tap(tester, '승차권 사기');
    expect(find.text('출발: 부산역 (지금 계신 곳)'), findsOneWidget);
    expect(find.text('부산'), findsNothing); // 출발역은 도착역으로 고를 수 없다
    expect(find.text('서울'), findsOneWidget);
  });

  testWidgets('미션: 미션의 출발역에서 표를 사고, 미션대로 사면 성공한다', (tester) async {
    // 연습 역이 무엇이든 미션의 출발역을 써야 한다.
    TrainPracticeStation.pinned = '부산';
    final mission = generatedTrainMissionFromJson({
      'id': 'ai-train-test-departure',
      'businessType': 'train',
      'title': '내일 동대구에서 대전 가는 표',
      'situation': '친구를 만나러 가요.',
      'goal': '내일 동대구에서 대전 가는 기차표를 어른 1명으로 사세요.',
      'level': 'easy',
      'timeLimitSec': null,
      'hints': ['처음 화면에서 지금 계신 곳이 동대구역인지 보고 "승차권 사기"를 누르세요.'],
      'train': {
        'arrival': '대전',
        'dayOffset': 1,
        'adults': 1,
        'children': 0,
        'seniors': 0,
        'kind': null,
        'departBeforeHour': null,
        'texts': ['동대구에서 대전 가는 표', '내일 출발', '어른 1명'],
        'departure': '동대구',
      },
    });
    await openTrain(tester, mission: mission);
    expect(find.text('동대구역'), findsOneWidget);

    await tap(tester, '승차권 사기');
    expect(find.text('출발: 동대구역 (지금 계신 곳)'), findsOneWidget);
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
    expect(tester.takeException(), isNull);
  });
}
