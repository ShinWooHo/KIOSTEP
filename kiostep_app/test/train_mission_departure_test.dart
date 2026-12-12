import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/train/train_kiosk.dart' show dateText;
import 'package:material_ui/material_ui.dart' show Draggable;

/// 미션 목록에 있는 정해 둔 기차 미션: 목록을 열 때마다 출발역이 바뀐다.
void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> openMissionList(WidgetTester tester) async {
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
  }

  // 다른 시험 파일처럼 끝나면 서울로 되돌린다(flutter_test_config.dart와 같은 값).
  tearDown(() => MockMissions.pinnedTrainDeparture = '서울');

  test('기차 미션은 부를 때마다 출발역이 바뀌고, 글과 정답이 함께 바뀐다', () {
    MockMissions.pinnedTrainDeparture = null;
    final seen = <String, Set<String>>{};
    final last = <String, String>{};
    for (var i = 0; i < 200; i++) {
      final missions = MockMissions.of(BusinessType.train);
      expect([for (final m in missions) m.id], ['train1', 'train2', 'train3']);
      for (final m in missions) {
        final goal = m.trainGoal!;
        expect(MockMissions.trainDepartures[m.id], contains(goal.departure));
        expect(goal.departure, isNot(goal.arrival));
        expect(goal.departure, isNot(last[m.id]), reason: '바로 전과 다른 역');
        expect(m.goal, contains('${goal.departure}에서 ${goal.arrival} 가는'));
        if (goal.departure != '서울') expect(m.goal, isNot(contains('서울')));
        seen.putIfAbsent(m.id, () => {}).add(goal.departure);
        last[m.id] = goal.departure;
      }
      expect(missions.first.title, '${last['train1']}에서 대전까지');
    }
    for (final id in MockMissions.trainDepartures.keys) {
      expect(seen[id], MockMissions.trainDepartures[id]!.toSet());
    }
  });

  test('출발역만 바뀌고 나머지 정답은 그대로다', () {
    MockMissions.pinnedTrainDeparture = '동대구';
    final hard = MockMissions.of(BusinessType.train).last.trainGoal!;
    expect(hard.departure, '동대구');
    expect(hard.arrival, '부산');
    expect(hard.dayOffset, 2);
    expect((hard.adults, hard.children, hard.seniors), (1, 1, 0));
    expect(hard.kind, TrainKind.fast);
    expect(hard.departBeforeHour, 12);
  });

  test('기차가 아닌 미션은 바뀌지 않는다', () {
    MockMissions.pinnedTrainDeparture = null;
    for (final type in BusinessType.values) {
      if (type == BusinessType.train) continue;
      expect(
        MockMissions.of(type),
        MockMissions.all.where((m) => m.type == type).toList(),
      );
    }
  });

  testWidgets('미션 목록에 바뀐 출발역이 제목과 목표에 보인다', (tester) async {
    MockMissions.pinnedTrainDeparture = '부산';
    await openMissionList(tester);
    expect(find.text('부산에서 대전까지'), findsOneWidget);
    expect(
      find.text('내일 부산에서 대전 가는 낮 12시 전에 떠나는 기차표를 어른 1명으로 사세요. 결제는 카드로 하세요.'),
      findsOneWidget,
    );
    expect(
      find.text('내일 부산에서 동대구 가는 낮 12시 이후에 떠나는 기차표를 경로 2명으로 사세요. 결제는 휴대폰으로 하세요.'),
      findsOneWidget,
    );
    expect(find.textContaining('서울에서'), findsNothing);
  });

  for (final departure in ['수원', '동대구', '부산']) {
    testWidgets('$departure에서 대전까지: 발매기가 $departure역이 되고 미션대로 사면 성공한다', (
      tester,
    ) async {
      MockMissions.pinnedTrainDeparture = departure;
      await openMissionList(tester);
      await tap(tester, '$departure에서 대전까지');
      await tap(tester, '시작하기');
      expect(currentMission.value?.id, 'train1');
      expect(currentMission.value?.trainGoal?.departure, departure);
      expect(find.text('$departure역'), findsOneWidget);

      await tap(tester, '승차권 사기');
      expect(find.text('출발: $departure역 (지금 계신 곳)'), findsOneWidget);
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
      await tap(tester, '카드 결제');
      final card = tester.getCenter(find.byType(Draggable<String>));
      final slot = tester.getCenter(find.text('카드 넣는 곳'));
      await tester.timedDragFrom(
        card,
        slot - card,
        const Duration(milliseconds: 600),
      );
      await tester.pumpAndSettle();
      await tap(tester, '카드 뺐어요 · 승차권 받기');

      expect(find.text('미션 성공!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
