import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/airport_presets.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/data/models.dart';

/// F-P01 공항 기본 미션: 오늘 실제 출발편으로, 본인 확인 방법마다 하나씩 만든다.
void main() {
  Flight real(String id, String airline, String dest, String time) =>
      Flight(id, airline, dest, time, gate: '10', terminal: 'T1', fromPublicData: true);

  final today = [
    real('KE123', '대한항공', '오사카/간사이', '09:30'),
    real('OZ456', '아시아나항공', '도쿄/나리타', '15:10'),
    real('7C789', '제주항공', '후쿠오카', '16:40'),
    real('LJ321', '진에어', '다낭', '18:05'),
    real('TW654', '티웨이항공', '방콕', '21:20'),
    real('AF267', '에어프랑스', '파리', '22:45'),
  ];

  test('여권 / 예약번호 / 전자항공권 번호 미션을 하나씩 만들고, 자리는 정하지 않는다', () {
    final missions = airportPresetMissions(today, DateTime(2026, 12, 14, 10));
    expect(missions, hasLength(3));
    expect(missions.map((m) => m.id), [
      airportPassportPreset,
      airportBookingPreset,
      airportEticketPreset,
    ]);
    expect(missions.map((m) => m.airportGoal!.idMethod), [
      'passport',
      'booking',
      'eticket',
    ]);
    expect(missions.map((m) => m.level), [
      MissionLevel.easy,
      MissionLevel.normal,
      MissionLevel.hard,
    ]);
    expect(missions.map((m) => m.airportGoal!.bags), [0, 1, 2]);
    for (final m in missions) {
      final goal = m.airportGoal!;
      expect(goal.seat, isNull);
      // 미션 편이 그대로 들어 있어, 목록에서 빠져도 키오스크가 같은 편을 보여 준다.
      expect(goal.flight?.flightId, goal.flightId);
      expect(m.goal, contains(goal.flightId));
      expect(m.type, BusinessType.airport);
    }
    expect(missions[0].goal, contains('본인 확인은 여권으로 하세요.'));
    expect(missions[1].goal, contains('본인 확인은 예약번호로 하세요.'));
    expect(missions[2].goal, contains('본인 확인은 전자항공권 번호로 하세요.'));
  });

  test('출발까지 3시간 넘게 남은 편 가운데, 서로 다른 국내 항공사로 고른다', () {
    final missions = airportPresetMissions(today, DateTime(2026, 12, 14, 12));
    final ids = missions.map((m) => m.airportGoal!.flightId).toList();
    // 12시면 15시 전에 뜨는 편(09:30 KE123)은 고르지 않는다.
    expect(ids, isNot(contains('KE123')));
    expect(ids.toSet(), hasLength(3));
    // 국내 항공사가 셋 넘게 있으면 외국 항공사는 고르지 않는다.
    expect(ids, isNot(contains('AF267')));
  });

  test('같은 날에는 다시 열어도 같은 미션이다', () {
    final a = airportPresetMissions(today, DateTime(2026, 12, 14, 10, 5));
    final b = airportPresetMissions(today, DateTime(2026, 12, 14, 10, 40));
    expect(
      a.map((m) => m.airportGoal!.flightId),
      b.map((m) => m.airportGoal!.flightId),
    );
  });

  test('밤늦게 3시간 뒤 편이 없으면 오늘 남은 편에서 고른다', () {
    final missions = airportPresetMissions(today, DateTime(2026, 12, 14, 22));
    expect(missions, hasLength(3));
  });

  test('서버에 못 붙어 공공데이터가 없으면 앱에 넣어 둔 미션을 쓴다', () {
    final missions = airportPresetMissions(builtinFlights, DateTime(2026, 12, 14, 10));
    expect(
      missions.map((m) => m.id),
      MockMissions.of(BusinessType.airport).map((m) => m.id),
    );
  });
}
