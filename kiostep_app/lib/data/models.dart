// 서버가 붙기 전까지 쓰는 화면용 데이터 모델.
// 나중에 서버 응답(JSON)을 받으면 fromJson 생성자만 추가하면 됩니다.

import 'train_kiosk_layout.dart';

enum BusinessType {
  cafe('카페', '☕'),
  train('기차', '🚆'),
  hospital('병원', '🏥'),
  fastfood('패스트푸드', '🍔'),
  cinema('영화관', '🎬'),
  airport('공항', '✈️');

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

  factory Station.fromJson(Map<String, dynamic>
    json) => Station(
        id: json['id'] as String,
        name: json['name'] as String,
        isMajor: json['isMajor'] as bool ? ?? false,
  );  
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
    this.arrivesNextDay = false, // ⬇ 추가
  });

  final String id;
  final String type; // KTX, ITX-새마을, 무궁화호 등
  final String number;
  final String departTime; // "09:00"
  final String arriveTime;
  final int adultPrice;
  final int seatsLeft;

  // ⬇ 추가: 도착이 다음 날이면 true (예: 23:10 출발 → 02:30 도착)
  final bool arrivesNextDay;

  bool get isSoldOut => seatsLeft == 0;

  /// 화면에 보여 줄 이름, 예) "KTX 015"
  String get label {
    final n = int.tryParse(number);
    return '$type ${n == null ? number : n.toString().padLeft(3, '0')}';
  }

  /// 빠른 열차(KTX 계열)인지. 공공데이터 등급인 KTX로 시작한다.
  bool get isFast => type.startsWith('KTX');

  /// 특실이 있는 열차인지, 연습에서는 빠른 열차만 특실이 있다고 본다.
  bool get hasSpecial => isFast;

  /// 특실 요금. 공공데이터에 없어서 일반실의 1.4배(100원 단위)로 연습용 계산
  int get specialprice => (adultPrice * 1.4 / 100).round() * 100;

  /// 특실 매진 여부. 공공데이터에 없어서 열차 번호로 연습용 값을 만듦
  bool get specialSoldOut =>
      isSoldOut || (int.tryParse(number) ?? 0) % 5 == 0;

  /// 좌석 등급별 어른 1명 요금.
  int priceOf(SeatClass seat) =>
      seat == SeatClass.special ? specialprice : adultPrice;


  /// 걸리는 시간(분). 다음 날 도착이면 하루를 더한다.
  int get minutes {
    int toMin(String hhmm) {
      final p = hhmm.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]);
    }

    var m = toMin(arriveTime) - toMin(departTime);
    if (arrivesNextDay || m < 0) m += 24 * 60;
    return m;
  }

  // ⬇ 추가
  factory Train.fromJson(Map<String, dynamic> json) => Train(
        id: json['id'] as String,
        type: json['type'] as String,
        number: json['number'] as String,
        departTime: json['departTime'] as String,
        arriveTime: json['arriveTime'] as String,
        adultPrice: json['adultPrice'] as int,
        seatsLeft: json['seatsLeft'] as int,
        arrivesNextDay: json['arrivesNextDay'] as bool? ?? false,
      );
}

/// 기차 예매 진행 중인 선택값. 화면을 넘어가며 하나씩 채워집니다.
class TrainBookingDraft {
  /// 이번 연습의 발매기 화면 구성. 승차권 사기를 누를 때 정한다.
  TrainKioskLayout layout = TrainKioskLayout.standard;

  Station? departure;
  Station? arrival;
  DateTime? date;
  TrainKind? kind;
  int adults = 1;
  int children = 0;
  int seniors = 0;
  Train? train;
  SeatClass seatClass = SeatClass.normal;
  PayMethod? payMethod;

  int get totalPeople => adults + children + seniors;

  /// 낼 돈. 어린이 50%, 경로 30% 할인(연습용 단순 계산)
  int get totalPrice {
    final t = train;
    if (t == null) return 0;
    final p = t.priceOf(seatClass);
    return adults * p + (children * p * 0.5).round() + (seniors * p * 0.7).round();
  }

  /// 예) "경로 1명 · 어른 2명"
  String get peopleText => [
    if (seniors > 0) '경로 $seniors명',
    if (adults > 0) '어른 $adults명',
    if (children > 0) '어린이 $children명',
  ].join(' · ');
}


/// 열차 종류(키오스크 3단계).
enum TrainKind {
  fast('빠른 열차', 'KTX · KTX-산천'),
  normal('보통 열차', 'ITX-새마을 · 무궁화호');

  const TrainKind(this.label, this.examples);
  final String label;
  final String examples;
}

/// 좌석 등급.
enum SeatClass {
  normal('일반실'),
  special('특실');

  const SeatClass(this.label);
  final String label;
}

/// 결제 방법. 기차·패스트푸드 키오스크의 결제 화면과 미션이 함께 쓴다.
enum PayMethod {
  card('card', '카드 결제', '카드', '카드로', '신용·체크카드'),
  phone('phone', '휴대폰 결제', '휴대폰', '휴대폰으로', '삼성페이 등 간편결제'),
  coupon('coupon', '쿠폰 사용', '쿠폰', '쿠폰으로', '기프티콘·모바일 쿠폰');

  const PayMethod(this.code, this.label, this.short, this.by, this.subtitle);

  /// 서버와 주고받는 값.
  final String code;

  /// 결제 화면의 단추 이름. 예) "카드 결제"
  final String label;

  /// 짧은 이름. 예) "카드"
  final String short;

  /// "~(으)로"를 붙인 말. 예) "카드로", "휴대폰으로"
  final String by;

  /// 단추 아래 설명. 예) "신용·체크카드"
  final String subtitle;

  /// 미션 목록에 보여 줄 한 줄. 예) "카드로 결제하기"
  String get missionStep => '$by 결제하기';

  /// 미션 목표 문장 뒤에 붙는 말. 예) "결제는 카드로 하세요."
  String get missionSentence => '결제는 $by 하세요.';

  /// 미션 도움말. 예) '결제 화면에서 "카드 결제"를 누르세요.'
  String get missionHint =>
      '결제 화면에서 "$label"${this == coupon ? '을' : '를'} 누르세요.';

  /// 채점에서 결제 방법이 달랐을 때의 말. [picked]는 실제로 고른 방법.
  String wrongReason(PayMethod? picked) =>
      '결제는 $by 해야 해요. (고른 것: ${picked?.label ?? '없음'})';

  /// 서버가 보낸 값을 읽는다. 모르는 값이나 null이면 null(결제 방법을 정하지 않은 미션).
  static PayMethod? byCode(Object? code) {
    for (final m in values) {
      if (m.code == code) return m;
    }
    return null;
  }

  /// 말로 고르기. "카드로 할게요", "휴대폰 결제", "쿠폰 쓸게요". 못 알아들으면 null.
  static PayMethod? fromVoice(String heard) {
    final text = heard.replaceAll(RegExp(r'\s+'), '');
    bool has(List<String> words) => words.any(text.contains);
    if (has(['쿠폰', '기프티콘', '바코드'])) return coupon;
    if (has(['휴대폰', '핸드폰', '페이', '간편'])) return phone;
    if (has(['카드', '신용', '체크'])) return card;
    return null;
  }
}