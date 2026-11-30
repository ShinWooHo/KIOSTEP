import '../hospital_models.dart';

/// 서버 없이 병원 화면을 그리기 위한 가짜 데이터.
class MockHospitalData {
  MockHospitalData._();

  static const clinicRoom = '본관 2층 내과 3진료실';
  static const appointmentTime = '오전 10:30';
  static const patientAmount = 12300;
  static const insuranceAmount = 28700;
  static Department get reservedDepartment => departments.first;

  static const departments = [
    Department(
      id: 'internal',
      name: '내과',
      emoji: '🩺',
      waiting: 7,
      hint: '감기, 소화불량, 혈압',
    ),
    Department(
      id: 'ortho',
      name: '정형외과',
      emoji: '🦴',
      waiting: 12,
      hint: '허리, 무릎, 관절 통증',
    ),
    Department(
      id: 'eye',
      name: '안과',
      emoji: '👁️',
      waiting: 4,
      hint: '눈 침침함, 백내장',
    ),
    Department(
      id: 'ent',
      name: '이비인후과',
      emoji: '👂',
      waiting: 5,
      hint: '귀, 코, 목',
    ),
    Department(
      id: 'derma',
      name: '피부과',
      emoji: '🧴',
      waiting: 3,
      hint: '가려움, 피부질환',
    ),
    Department(
      id: 'family',
      name: '가정의학과',
      emoji: '🏠',
      waiting: 2,
      hint: '어디로 갈지 모를 때',
    ),
    Department(
      id: 'dental',
      name: '치과',
      emoji: '🦷',
      waiting: 6,
      hint: '치아, 잇몸',
    ),
    Department(
      id: 'rehab',
      name: '재활의학과',
      emoji: '🚶',
      waiting: 8,
      hint: '물리치료',
    ),
  ];
}
