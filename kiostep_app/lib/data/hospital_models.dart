// 병원 키오스크 화면용 모델.

enum HospitalService {
  reception('진료 접수', '예약 진료 또는 현장 접수', '📝'),
  payment('진료비 수납', '진료비 확인 및 카드 결제', '💳'),
  certificate('서류 발급', '처방전 발급 연습', '🖨️');

  const HospitalService(this.label, this.description, this.emoji);
  final String label;
  final String description;
  final String emoji;

  int get totalSteps => switch (this) {
    reception => 4,
    payment => 5,
    certificate => 4,
  };
}

class Department {
  const Department({
    required this.id,
    required this.name,
    required this.emoji,
    required this.waiting,
    this.hint,
  });

  final String id;
  final String name;
  final String emoji;
  final int waiting; // 현재 대기 인원
  final String? hint; // "이럴 때 가요" 설명
}

class HospitalVisit {
  HospitalVisit({required this.service, this.hasReservation = false});

  final HospitalService service;
  final bool hasReservation;
  String birth = ''; // 생년월일 6자리
  String phoneTail = ''; // 휴대폰 뒷자리 4자리
  Department? department;
}
