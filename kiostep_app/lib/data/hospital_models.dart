// 병원 키오스크 화면용 모델.

enum HospitalService {
  reception('진료 접수', '오늘 진료를 접수해요', '📝'),
  payment('수납하기', '진료비를 계산해요', '💳'),
  certificate('서류 발급', '처방전·진단서를 뽑아요', '🖨️');

  const HospitalService(this.label, this.description, this.emoji);
  final String label;
  final String description;
  final String emoji;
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
  HospitalService? service;
  String birth = ''; // 생년월일 6자리
  String phoneTail = ''; // 휴대폰 뒷자리 4자리
  Department? department;
  int? ticketNumber;
}
