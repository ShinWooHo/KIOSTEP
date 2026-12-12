import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/cafe_models.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mock/mock_cafe_data.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/data/models.dart';

/// F-MS01 기차 미션 채점, 그리고 틀린 단계 알려 주기.
void main() {
  Mission mission(String id) => MockMissions.all.firstWhere((m) => m.id == id);

  // 미션을 하는 날을 정해 둔다(월말이라 모레는 다음 달이 된다).
  final today = DateTime(2026, 11, 29);

  Train train(String departTime, {String type = 'KTX'}) => Train(
    id: 't',
    type: type,
    number: '101',
    departTime: departTime,
    arriveTime: '23:00',
    adultPrice: 50000,
    seatsLeft: 10,
  );

  TrainBookingDraft draft({
    required String arrival,
    required DateTime date,
    int adults = 1,
    int children = 0,
    int seniors = 0,
    TrainKind kind = TrainKind.fast,
    String departTime = '09:00',
    PayMethod? pay = PayMethod.card,
  }) =>
      TrainBookingDraft()
        ..departure = const Station(id: 'seoul', name: '서울')
        ..arrival = Station(id: arrival, name: arrival)
        ..date = date
        ..kind = kind
        ..adults = adults
        ..children = children
        ..seniors = seniors
        ..train = train(departTime)
        ..payMethod = pay;

  test('미션대로 표를 사면 성공', () {
    final grade = gradeTrainMission(
      mission('train1'),
      draft(arrival: '대전', date: DateTime(2026, 11, 30)),
      40,
      today: today,
    )!;
    expect(grade.success, isTrue);
    expect(grade.elapsedSec, 40);
    expect(grade.wrongSteps, isEmpty);
  });

  test('도착역과 날짜가 다르면 그 단계가 틀렸다고 나온다', () {
    final grade = gradeTrainMission(
      mission('train1'),
      draft(arrival: '부산', date: today),
      40,
      today: today,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons, hasLength(2));
    expect(grade.reasons.last, contains('내일 11월 30일'));
    expect(grade.wrongSteps, ['도착역', '날짜']);
  });

  test('인원이 다르면 지금 고른 인원과 함께 알려 준다', () {
    final grade = gradeTrainMission(
      mission('train2'),
      draft(
        arrival: '동대구',
        date: DateTime(2026, 11, 30),
        adults: 2,
        departTime: '13:00',
        pay: PayMethod.phone,
      ),
      60,
      today: today,
    )!;
    expect(grade.reasons.single, '경로 2명 표여야 해요. (지금 어른 2명)');
    expect(grade.wrongSteps, ['인원']);
  });

  test('모레는 달이 바뀌어도 맞게 센다', () {
    final grade = gradeTrainMission(
      mission('train3'),
      draft(
        arrival: '부산',
        date: DateTime(2026, 12, 1),
        children: 1,
        departTime: '08:00',
        pay: PayMethod.coupon,
      ),
      100,
      today: today,
    )!;
    expect(grade.success, isTrue);
  });

  test('열차 종류와 출발 시각도 본다', () {
    final grade = gradeTrainMission(
      mission('train3'),
      draft(
        arrival: '부산',
        date: DateTime(2026, 12, 1),
        children: 1,
        kind: TrainKind.normal,
        departTime: '12:00',
        pay: PayMethod.coupon,
      ),
      100,
      today: today,
    )!;
    expect(grade.wrongSteps, ['종류', '열차']);
    expect(grade.reasons.last, '낮 12시 전에 떠나는 열차를 골라야 해요. (고른 열차: 12:00)');
  });

  test('정해 둔 기차 미션은 낮 12시 전 아니면 낮 12시 이후에 떠나는 열차여야 한다', () {
    final missions = MockMissions.all.where((m) => m.trainGoal != null).toList();
    expect([for (final m in missions) m.id], ['train1', 'train2', 'train3']);
    // train1·train3는 낮 12시 전, train2는 낮 12시 이후.
    expect([for (final m in missions) m.trainGoal!.departBeforeHour], [12, null, 12]);
    expect([for (final m in missions) m.trainGoal!.departFromHour], [null, 12, null]);
    expect(MockMissions.trainNoonHour, 12);

    const morning = ['05:10', '09:00', '11:59'];
    const afternoon = ['12:00', '14:30', '21:40'];
    for (final m in missions) {
      final goal = m.trainGoal!;
      final before = goal.departBeforeHour != null;
      final words = before ? '낮 12시 전에 떠나는' : '낮 12시 이후에 떠나는';
      expect(goal.departTime, isNull, reason: '몇 시 몇 분 열차라고 정하지 않는다');
      expect(m.goal, contains(words));
      expect(
        m.hints,
        contains(before ? MockMissions.trainBeforeNoonHint : MockMissions.trainAfterNoonHint),
      );

      TrainBookingDraft right(String departTime) => draft(
        arrival: goal.arrival,
        date: DateTime(today.year, today.month, today.day + goal.dayOffset),
        adults: goal.adults,
        children: goal.children,
        seniors: goal.seniors,
        kind: goal.kind ?? TrainKind.normal,
        departTime: departTime,
        pay: goal.pay,
      );
      // 맞는 쪽이면 어느 열차든 된다. 낮 12시 정각은 "이후" 쪽이다.
      for (final ok in before ? morning : afternoon) {
        expect(gradeTrainMission(m, right(ok), 30, today: today)!.success, isTrue, reason: '${m.id} $ok');
      }
      // 반대쪽 열차는 안 되고, 틀린 단계는 열차다.
      for (final wrong in before ? afternoon : morning) {
        final grade = gradeTrainMission(m, right(wrong), 30, today: today)!;
        expect(grade.success, isFalse, reason: '${m.id} $wrong');
        expect(grade.wrongSteps, ['열차']);
        expect(grade.reasons.single, '$words 열차를 골라야 해요. (고른 열차: $wrong)');
      }
    }
  });

  test('정해 둔 기차 미션은 결제 수단까지 정해져 있고, 다른 수단으로 내면 결제 단계가 틀린 것이다', () {
    final missions = MockMissions.all.where((m) => m.trainGoal != null).toList();
    expect(
      [for (final m in missions) m.trainGoal!.pay],
      [PayMethod.card, PayMethod.phone, PayMethod.coupon],
    );
    for (final m in missions) {
      final pay = m.trainGoal!.pay!;
      // 목표 문장 끝에 무엇으로 낼지 적혀 있고, 도움말도 있다.
      expect(m.goal, endsWith(pay.missionSentence));
      expect(m.hints, contains(pay.missionHint));
    }

    // 표는 맞게 샀지만 카드로 내야 하는데 휴대폰으로 냈다.
    final grade = gradeTrainMission(
      mission('train1'),
      draft(arrival: '대전', date: DateTime(2026, 11, 30), pay: PayMethod.phone),
      40,
      today: today,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, '결제는 카드로 해야 해요. (고른 것: 휴대폰 결제)');
    expect(grade.wrongSteps, ['결제']);

    // 결제 수단을 정하지 않은 미션(예전 서버)은 아무 수단으로 내도 된다.
    const old = Mission(
      id: 'old',
      type: BusinessType.train,
      title: '',
      goal: '',
      level: MissionLevel.easy,
      trainGoal: TrainMissionGoal(arrival: '대전', dayOffset: 1, adults: 1),
    );
    expect(
      gradeTrainMission(
        old,
        draft(arrival: '대전', date: DateTime(2026, 11, 30), pay: PayMethod.coupon),
        40,
        today: today,
      )!.success,
      isTrue,
    );
  });

  test('결제 수단을 말로 알아듣는다', () {
    expect(PayMethod.fromVoice('카드로 할게요'), PayMethod.card);
    expect(PayMethod.fromVoice('휴대폰 결제요'), PayMethod.phone);
    expect(PayMethod.fromVoice('삼성 페이'), PayMethod.phone);
    expect(PayMethod.fromVoice('쿠폰 쓸게요'), PayMethod.coupon);
    expect(PayMethod.fromVoice('기프티콘 있어요'), PayMethod.coupon);
    expect(PayMethod.fromVoice('현금이요'), isNull);
    expect(PayMethod.byCode('phone'), PayMethod.phone);
    expect(PayMethod.byCode(null), isNull);
    expect(PayMethod.byCode('cash'), isNull);
  });

  test('제한 시간을 넘기면 표가 맞아도 실패하고, 틀린 단계는 없다', () {
    final grade = gradeTrainMission(
      mission('train2'),
      draft(
        arrival: '동대구',
        date: DateTime(2026, 11, 30),
        adults: 0,
        seniors: 2,
        departTime: '13:00',
        pay: PayMethod.phone,
      ),
      241,
      today: today,
    )!;
    expect(grade.success, isFalse);
    expect(grade.reasons.single, contains('제한 시간'));
    expect(grade.wrongSteps, isEmpty);
  });

  test('채점 기준이 없는 미션은 기차 채점을 하지 않는다', () {
    expect(
      gradeTrainMission(mission('cafe1'), TrainBookingDraft(), 10),
      isNull,
    );
  });

  test('카페 채점도 틀린 단계(방법, 메뉴)를 알려 준다', () {
    final grade = gradeCafeMission(
      mission('cafe1'),
      CafeOrder()
        ..dining = DiningOption.takeOut
        ..cart.add(
          CartItem(
            item: MockCafeData.items.firstWhere((m) => m.id == 'mega-americano'),
            temperature: Temperature.iced,
          ),
        ),
      30,
      pay: PayMethod.card,
    )!;
    expect(grade.wrongSteps, ['방법', '메뉴']);
  });
}