import 'dart:math';

import '../core/format.dart';
import 'hospital_models.dart';
import 'mission_models.dart';
import 'mock/mock_hospital_data.dart';
import 'models.dart';

/// 실제 연습 단말기에 있는 업무와 진료과로만 과제를 구성한다.
final hospitalMissions = <Mission>[
  Mission(
    id: 'hospital-arrival',
    type: BusinessType.hospital,
    level: MissionLevel.easy,
    title: '예약한 진료에 도착했어요',
    story:
        '오늘 ${MockHospitalData.appointmentTime}에 ${MockHospitalData.reservedDepartment.name} 예약이 있어요.',
    goal: '예약 내역을 확인하고 병원에 도착했다고 알려 주세요.',
    hints: ['첫 화면에서 ‘예약 확인’을 눌러 보세요.'],
    hospitalGoal: const HospitalMissionGoal(
      HospitalService.reception,
      reserved: true,
    ),
  ),
  for (final department in MockHospitalData.departments)
    Mission(
      id: 'hospital-walkin-${department.id}',
      type: BusinessType.hospital,
      level: MissionLevel.easy,
      title: '${department.name} 당일 접수',
      story: '예약 없이 병원에 왔어요.',
      goal: '${department.name}에 진료를 접수하고 대기 번호를 확인하세요.',
      hints: ['‘진료 접수’를 누르고 본인 확인을 마친 뒤 진료과를 골라 보세요.'],
      hospitalGoal: HospitalMissionGoal(
        HospitalService.reception,
        departmentId: department.id,
      ),
    ),
  Mission(
    id: 'hospital-payment',
    type: BusinessType.hospital,
    level: MissionLevel.normal,
    title: '진료를 마치고 카드로 수납하기',
    story: '진료를 마치고 수납 안내를 받았어요.',
    goal:
        '본인 부담금 ${won(MockHospitalData.patientAmount)}을 카드로 내고 영수증과 처방전을 받으세요.',
    hints: ['‘진료비 수납’을 누르세요.', '카드를 넣은 뒤 회수하면 서류가 나와요.'],
    hospitalGoal: const HospitalMissionGoal(HospitalService.payment),
  ),
  const Mission(
    id: 'hospital-prescription',
    type: BusinessType.hospital,
    level: MissionLevel.easy,
    title: '약국에 가져갈 처방전 받기',
    story: '수납을 마쳤어요. 약국에 제출할 처방전이 필요해요.',
    goal: '서류 발급에서 오늘의 원외 처방전 한 장을 출력하세요.',
    hints: ['첫 화면의 진료 후 업무에서 ‘서류 발급’을 찾아보세요.'],
    hospitalGoal: HospitalMissionGoal(HospitalService.certificate),
  ),
];

/// 업무 유형을 한 바퀴씩 섞어 진료과 수가 많은 현장 접수에 치우치지 않게 한다.
class HospitalMissionGenerator {
  HospitalMissionGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;
  final _groups = <List<Mission>>[];
  final _walkIns = <Mission>[];
  List<Mission>? _previousGroup;

  late final _choices = [
    for (final service in HospitalService.values)
      hospitalMissions
          .where(
            (m) =>
                m.hospitalGoal!.service == service && !m.hospitalGoal!.reserved,
          )
          .toList(),
    hospitalMissions.where((m) => m.hospitalGoal!.reserved).toList(),
  ];

  Mission next() {
    if (_groups.isEmpty) {
      _groups.addAll([..._choices]..shuffle(_random));
      if (_groups.last == _previousGroup) {
        _groups.insert(0, _groups.removeLast());
      }
    }
    final group = _groups.removeLast();
    _previousGroup = group;
    if (group.length == 1) return group.single;
    if (_walkIns.isEmpty) _walkIns.addAll([...group]..shuffle(_random));
    return _walkIns.removeLast();
  }
}

final hospitalMissionGenerator = HospitalMissionGenerator();
