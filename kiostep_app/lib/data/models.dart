// 서버가 붙기 전까지 쓰는 화면용 데이터 모델.
// 나중에 서버 응답(JSON)을 받으면 fromJson 생성자만 추가하면 됩니다.

enum BusinessType {
  cafe('카페', '☕'),
  train('기차', '🚆'),
  hospital('병원', '🏥');

  const BusinessType(this.label, this.emoji);
  final String label;
  final String emoji;
}

enum PracticeMode {
  practice('연습하기', '천천히 따라 하며 익혀요'),
  mission('미션하기', '주어진 과제를 혼자 해 봐요');

  const PracticeMode(this.label, this.description);
  final String label;
  final String description;
}

class Station {
  const Station({required this.id, required this.name, this.isMajor = false});
  final String id;
  final String name;

  /// 주요역이면 첫 화면에 크게 보여 줍니다.
  final bool isMajor;
}

class Train {
  const Train({
    required this.id,
    required this.type,
    required this.number,
    required this.departTime,
    required this.arriveTime,
    required this.adultPrice,
    required this.seatsLeft,
  });

  final String id;
  final String type; // KTX, ITX-새마을, 무궁화호 등
  final String number;
  final String departTime; // "09:00"
  final String arriveTime;
  final int adultPrice;
  final int seatsLeft;

  bool get isSoldOut => seatsLeft == 0;
}

/// 기차 예매 진행 중인 선택값. 화면을 넘어가며 하나씩 채워집니다.
class TrainBookingDraft {
  Station? departure;
  Station? arrival;
  DateTime? date;
  int adults = 1;
  int children = 0;
  int seniors = 0;
  Train? train;

  int get totalPeople => adults + children + seniors;
}
