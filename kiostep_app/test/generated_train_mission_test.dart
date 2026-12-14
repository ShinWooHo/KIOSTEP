import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';

/// F-MS03 서버(AI)가 만든 기차 미션을 앱이 읽고 채점할 수 있는지.
void main() {
  // 서버 응답 모양 그대로(어려움: 모레 부산, 빠른 열차, 오전 11시 전, 어른 1명·어린이 1명).
  final json = <String, dynamic>{
    'id': 'ai-train-179578000012',
    'businessType': 'train',
    'title': '모레 수원에서 부산 가는 빠른 열차',
    'situation': '손주와 같이 나들이를 가요.',
    'goal': '모레 수원에서 부산 가는 오전 11시 전에 떠나는 빠른 열차 표를 어른 1명 · 어린이 1명으로 사세요.',
    'level': 'hard',
    'timeLimitSec': 300,
    'hints': ['처음 화면에서 "승차권 사기"를 누르세요.'],
    'dining': null,
    'lines': [],
    'aiWritten': true,
    'train': {
      'arrival': '부산',
      'dayOffset': 2,
      'adults': 1,
      'children': 1,
      'seniors': 0,
      'kind': 'fast',
      'departBeforeHour': 11,
      'texts': ['수원에서 부산 가는 표', '모레 출발', '어른 1명 · 어린이 1명', '빠른 열차', '오전 11시 전에 출발'],
      'departure': '수원',
    },
  };

  final today = DateTime(2026, 11, 27);

  TrainBookingDraft draft({
    String arrival = '부산',
    int adults = 1,
    int children = 1,
    String departTime = '09:30',
  }) =>
      TrainBookingDraft()
        ..departure = const Station(id: 'suwon', name: '수원')
        ..arrival = Station(id: arrival, name: arrival)
        ..date = DateTime(2026, 11, 29)
        ..kind = TrainKind.fast
        ..adults = adults
        ..children = children
        ..train = Train(
          id: 't',
          type: 'KTX',
          number: '101',
          departTime: departTime,
          arriveTime: '12:00',
          adultPrice: 59800,
          seatsLeft: 10,
        );

  test('기차 미션 응답을 읽으면 목록과 채점 기준이 함께 들어온다', () {
    final m = generatedTrainMissionFromJson(json);
    expect(m.id, 'ai-train-179578000012');
    expect(m.type, BusinessType.train);
    expect(m.level, MissionLevel.hard);
    expect(m.story, '손주와 같이 나들이를 가요.');
    expect(m.steps, hasLength(5));
    expect(m.steps.first, '수원에서 부산 가는 표');
    expect(m.cafeGoal, isNull);

    final goal = m.trainGoal!;
    expect(goal.departure, '수원');
    expect(goal.arrival, '부산');
    expect(goal.dayOffset, 2);
    expect(goal.peopleText, '어른 1명 · 어린이 1명');
    expect(goal.kind, TrainKind.fast);
    expect(goal.departBeforeHour, 11);
  });

  test('만든 미션대로 사면 성공, 역이나 시각이 다르면 실패', () {
    final m = generatedTrainMissionFromJson(json);
    expect(gradeTrainMission(m, draft(), 120, today: today)!.success, isTrue);

    final wrong = gradeTrainMission(
      m,
      draft(arrival: '대전', departTime: '14:00'),
      120,
      today: today,
    )!;
    expect(wrong.wrongSteps, ['도착역', '열차']);
  });

  test('떠나는 시각을 정한 미션은 그 시각의 열차만 맞다', () {
    // 서버가 실제 시간표에서 고른 열차: 09:30에 떠나는 빠른 열차.
    final m = generatedTrainMissionFromJson({
      ...json,
      'train': {
        ...json['train'] as Map<String, dynamic>,
        'departBeforeHour': null,
        'departTime': '09:30',
      },
    });
    expect(m.trainGoal!.departTime, '09:30');
    expect(m.trainGoal!.departTimeText, '오전 9시 30분');
    expect(gradeTrainMission(m, draft(), 120, today: today)!.success, isTrue);

    // 같은 9시대라도 다른 열차면 틀린다.
    final wrong = gradeTrainMission(m, draft(departTime: '09:55'), 120, today: today)!;
    expect(wrong.success, isFalse);
    expect(wrong.wrongSteps, ['열차']);
    expect(wrong.reasons.single, contains('오전 9시 30분에 떠나는 열차'));
  });

  test('낮 12시 이후 미션은 12시 정각 열차부터 맞고, 그 전 열차는 틀린다', () {
    // 지금 서버가 보내는 모양: 낮 12시 전이면 departBeforeHour 12, 이후면 departFromHour 12.
    final m = generatedTrainMissionFromJson({
      ...json,
      'goal': '모레 수원에서 부산 가는 낮 12시 이후에 떠나는 빠른 열차 표를 어른 1명 · 어린이 1명으로 사세요.',
      'train': {
        ...json['train'] as Map<String, dynamic>,
        'departBeforeHour': null,
        'departFromHour': 12,
        'departTime': null,
        'texts': ['수원에서 부산 가는 표', '모레 출발', '어른 1명 · 어린이 1명', '빠른 열차', '낮 12시 이후에 출발'],
      },
    });
    expect(m.trainGoal!.departFromHour, 12);
    expect(m.trainGoal!.departBeforeHour, isNull);
    expect(m.steps.last, '낮 12시 이후에 출발');
    for (final ok in ['12:00', '15:40', '22:10']) {
      expect(gradeTrainMission(m, draft(departTime: ok), 120, today: today)!.success, isTrue, reason: ok);
    }
    final wrong = gradeTrainMission(m, draft(departTime: '11:59'), 120, today: today)!;
    expect(wrong.success, isFalse);
    expect(wrong.wrongSteps, ['열차']);
    expect(wrong.reasons.single, '낮 12시 이후에 떠나는 열차를 골라야 해요. (고른 열차: 11:59)');
  });

  test('낮 12시 전 미션은 11시 59분 열차까지 맞다', () {
    final m = generatedTrainMissionFromJson({
      ...json,
      'train': {
        ...json['train'] as Map<String, dynamic>,
        'departBeforeHour': 12,
        'departFromHour': null,
      },
    });
    expect(m.trainGoal!.departBeforeHour, 12);
    expect(m.trainGoal!.departFromHour, isNull);
    expect(gradeTrainMission(m, draft(departTime: '11:59'), 120, today: today)!.success, isTrue);
    final wrong = gradeTrainMission(m, draft(departTime: '12:00'), 120, today: today)!;
    expect(wrong.wrongSteps, ['열차']);
    expect(wrong.reasons.single, '낮 12시 전에 떠나는 열차를 골라야 해요. (고른 열차: 12:00)');
  });

  test('시각을 읽는 글', () {
    String? text(String t) =>
        TrainMissionGoal(arrival: '대전', dayOffset: 1, departTime: t).departTimeText;
    expect(text('12:00'), '낮 12시');
    expect(text('14:05'), '오후 2시 5분');
    expect(const TrainMissionGoal(arrival: '대전', dayOffset: 1).departTimeText, isNull);
  });

  test('쉬운 미션은 종류와 시각을 보지 않는다', () {
    final m = generatedTrainMissionFromJson({
      ...json,
      'level': 'easy',
      'timeLimitSec': null,
      'train': {
        'arrival': '대전',
        'dayOffset': 1,
        'adults': 1,
        'children': 0,
        'seniors': 0,
        'kind': null,
        'departBeforeHour': null,
        'texts': ['대전 가는 표', '내일 출발', '어른 1명'],
      },
    });
    expect(m.timeLimitSec, isNull);
    expect(m.trainGoal!.kind, isNull);
    expect(m.trainGoal!.departBeforeHour, isNull);
    // 출발역을 보내지 않는 예전 서버의 미션은 서울에서 떠난다.
    expect(m.trainGoal!.departure, '서울');
  });
}