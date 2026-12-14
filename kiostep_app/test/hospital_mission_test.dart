import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/hospital_missions.dart';
import 'package:kiostep_app/data/hospital_models.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mock/mock_hospital_data.dart';

void main() {
  test('네 업무가 고르게 나오고 모든 현장 진료과를 한 번씩 연습한다', () {
    final generator = HospitalMissionGenerator(random: Random(19));
    final ids = <String>{};
    String? previous;
    for (final _ in MockHospitalData.departments) {
      final tasks = <(HospitalService, bool)>{};
      for (var i = 0; i < 4; i++) {
        final mission = generator.next();
        final goal = mission.hospitalGoal!;
        tasks.add((goal.service, goal.reserved));
        expect(mission.id, isNot(previous));
        previous = mission.id;
        ids.add(mission.id);
        expect(mission.timeLimitSec, isNull);
      }
      expect(tasks, hasLength(4));
    }
    expect(ids, hospitalMissions.map((m) => m.id).toSet());
  });

  test('각 미션은 알맞은 실제 업무와 진료과에서만 성공한다', () {
    final visits = [
      for (final department in MockHospitalData.departments)
        HospitalVisit(service: HospitalService.reception)
          ..department = department,
      HospitalVisit(service: HospitalService.reception, hasReservation: true)
        ..department = MockHospitalData.reservedDepartment,
      HospitalVisit(service: HospitalService.payment),
      HospitalVisit(service: HospitalService.certificate),
    ];
    for (final m in hospitalMissions) {
      final successful = visits.where(
        (v) => gradeHospitalMission(m, v, 300)!.success,
      );
      expect(successful, hasLength(1), reason: m.title);
      final visit = successful.single;
      if (m.id.startsWith('hospital-walkin-')) {
        expect(m.title, contains(visit.department!.name));
      } else if (m.id == 'hospital-arrival') {
        expect(visit.hasReservation, isTrue);
      } else {
        expect(
          visit.service,
          m.id == 'hospital-payment'
              ? HospitalService.payment
              : HospitalService.certificate,
        );
      }
    }
  });

  test('가입할 때 적은 생년월일 6자리를 그대로 눌러야 병원 미션이 인정된다', () {
    final m = hospitalMissions.firstWhere(
      (m) => m.hospitalGoal!.service == HospitalService.payment,
    );
    HospitalVisit visit(String birth) =>
        HospitalVisit(service: HospitalService.payment)..birth = birth;

    expect(gradeHospitalMission(m, visit('550312'), 60, birthYear: 1955, birth6: '550312')!.success, isTrue);
    // 해는 같아도 월·일이 다르면 인정하지 않는다.
    final wrong = gradeHospitalMission(m, visit('550101'), 60, birthYear: 1955, birth6: '550312')!;
    expect(wrong.success, isFalse);
    expect(wrong.wrongSteps, contains('환자 확인'));
    // 생년월일 없이 출생연도만 있는 예전 회원은 앞 두 자리만 본다.
    expect(gradeHospitalMission(m, visit('550101'), 60, birthYear: 1955)!.success, isTrue);
  });
}
