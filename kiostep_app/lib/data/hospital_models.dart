// 병원 키오스크 화면용 모델.

enum HospitalLayout { grouped, tiles, desks }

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
  HospitalVisit({
    required this.service,
    this.hasReservation = false,
    this.layout = HospitalLayout.grouped,
  });

  final HospitalService service;
  final bool hasReservation;
  final HospitalLayout layout;
  String birth = ''; // 생년월일 6자리
  String phoneTail = ''; // 휴대폰 뒷자리 4자리
  Department? department;

  /// 누른 생년월일의 앞 두 자리(태어난 해). 아직 두 자리를 누르지 않았으면 null.
  /// 예) 550312 → 55
  int? get birthYy =>
      birth.length < 2 ? null : int.tryParse(birth.substring(0, 2));
}
