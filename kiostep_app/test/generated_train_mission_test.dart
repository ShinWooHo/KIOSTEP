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
    'title': '모레 부산 가는 빠른 열차',
    'situation': '손주와 같이 나들이를 가요.',
    'goal': '모레 부산 가는 오전 11시 전에 떠나는 빠른 열차 표를 어른 1명 · 어린이 1명으로 사세요.',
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
      'texts': ['부산 가는 표', '모레 출발', '어른 1명 · 어린이 1명', '빠른 열차', '오전 11시 전에 출발'],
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
        ..departure = const Station(id: 'seoul', name: '서울')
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
    expect(m.steps.first, '부산 가는 표');
    expect(m.cafeGoal, isNull);

    final goal = m.trainGoal!;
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
  });
}