import 'dart:math';

import '../cafe_models.dart';
import '../extra_missions.dart';
import '../hospital_models.dart';
import '../mission_models.dart';
import '../models.dart';

/// 정해 둔 미션 목록. 카페 미션은 카페마다 하나씩 있고, 그 카페의 실제 메뉴로 채점한다.
class MockMissions {
  MockMissions._();

  /// 정해 둔 기차 미션이 떠나는 때를 나누는 시(時). 미션은 "낮 12시 전에 떠나는 열차"
  /// (11시 59분까지)이거나 "낮 12시 이후에 떠나는 열차"(12시 정각부터)다.
  /// 서버가 만드는 기차 미션도 같은 값을 쓴다.
  static const int trainNoonHour = 12;

  static const String trainBeforeNoonHint =
      '열차 목록에서 출발 시각을 보고 낮 12시 전에 떠나는 열차를 고르세요. '
      '낮 12시 정각이나 그 뒤에 떠나는 열차는 안 돼요.';

  static const String trainAfterNoonHint =
      '열차 목록에서 출발 시각을 보고 낮 12시 이후에 떠나는 열차를 고르세요. '
      '낮 12시 전에 떠나는 열차는 안 돼요. 안 보이면 "다음 열차"를 누르세요.';

  static const all = [
    // 카페
    Mission(
      id: 'cafe1',
      type: BusinessType.cafe,
      level: MissionLevel.easy,
      title: '아메리카노 한 잔',
      goal: '따뜻한 아메리카노 1잔을 매장에서 먹고 가게 주문하세요. 결제는 카드로 하세요.',
      hints: [
        '처음에 "매장에서 먹어요"를 고르세요.',
        '커피 탭에서 아메리카노를 찾으세요.',
        '결제 화면에서 "카드 결제"를 누르세요.',
      ],
      cafeBrand: 'mega',
      cafeGoal: CafeMissionGoal(
        dining: DiningOption.dineIn,
        pay: PayMethod.card,
        lines: [
          CafeMissionLine(
            'mega-americano',
            '아메리카노',
            1,
            temperature: Temperature.hot,
          ),
        ],
      ),
    ),
    Mission(
      id: 'cafe2',
      type: BusinessType.cafe,
      level: MissionLevel.normal,
      title: '손주와 함께',
      goal: '차가운 카페라떼 1잔과 딸기라떼 1잔을 포장 주문하세요. 결제는 휴대폰으로 하세요.',
      timeLimitSec: 180,
      hints: ['결제 화면에서 "휴대폰 결제"를 누르세요.'],
      cafeBrand: 'compose',
      cafeGoal: CafeMissionGoal(
        dining: DiningOption.takeOut,
        pay: PayMethod.phone,
        lines: [
          CafeMissionLine(
            'compose-latte',
            '카페라떼',
            1,
            temperature: Temperature.iced,
          ),
          CafeMissionLine('compose-strawberry', '딸기라떼', 1),
        ],
      ),
    ),
    Mission(
      id: 'cafe3',
      type: BusinessType.cafe,
      level: MissionLevel.hard,
      title: '친구들 몫까지',
      goal: '자몽에이드 2잔, 빽사이즈 아메리카노 1잔, 사라다빵 1개를 주문하세요. 결제는 쿠폰으로 하세요.',
      timeLimitSec: 240,
      hints: [
        '빽사이즈 아메리카노는 커피 탭에 따로 있어요.',
        '사라다빵은 디저트 탭에 있어요.',
        '결제 화면에서 "쿠폰 사용"을 누르세요.',
      ],
      cafeBrand: 'paik',
      cafeGoal: CafeMissionGoal(
        pay: PayMethod.coupon,
        lines: [
          CafeMissionLine('paik-grapefruit', '자몽에이드', 2),
          CafeMissionLine('paik-big-americano', '빽사이즈 아메리카노', 1),
          CafeMissionLine('paik-salad-bread', '사라다빵', 1),
        ],
      ),
    ),
    // 기차 (여기 적힌 서울은 기본 출발역이다. 목록을 만들 때 [of]가 출발역을 바꾼다)
    // 떠나는 때는 미션마다 "낮 12시 전" 아니면 "낮 12시 이후"다(서버가 만드는 기차 미션과 같다).
    // train1·train3는 낮 12시 전, train2는 낮 12시 이후.
    Mission(
      id: 'train1',
      type: BusinessType.train,
      level: MissionLevel.easy,
      title: '서울에서 대전까지',
      goal: '내일 서울에서 대전 가는 낮 12시 전에 떠나는 기차표를 어른 1명으로 사세요. 결제는 카드로 하세요.',
      hints: [
        '처음 화면에서 "승차권 사기"를 누르세요.',
        '날짜 화면에서 "내일"을 누르세요.',
        trainBeforeNoonHint,
        '결제 화면에서 "카드 결제"를 누르세요.',
      ],
      trainGoal: TrainMissionGoal(
        arrival: '대전',
        dayOffset: 1,
        adults: 1,
        departBeforeHour: trainNoonHour,
        pay: PayMethod.card,
      ),
    ),
    Mission(
      id: 'train2',
      type: BusinessType.train,
      level: MissionLevel.normal,
      title: '부부 여행',
      goal: '내일 서울에서 동대구 가는 낮 12시 이후에 떠나는 기차표를 경로 2명으로 사세요. 결제는 휴대폰으로 하세요.',
      timeLimitSec: 240,
      hints: [
        '인원 화면에서 어른은 0명, 경로는 2명으로 바꾸세요.',
        trainAfterNoonHint,
        '결제 화면에서 "휴대폰 결제"를 누르세요.',
      ],
      trainGoal: TrainMissionGoal(
        arrival: '동대구',
        dayOffset: 1,
        seniors: 2,
        departFromHour: trainNoonHour,
        pay: PayMethod.phone,
      ),
    ),
    Mission(
      id: 'train3',
      type: BusinessType.train,
      level: MissionLevel.hard,
      title: '오전 KTX 타기',
      goal: '모레 서울에서 부산 가는 낮 12시 전에 떠나는 빠른 열차 표를 어른 1명·어린이 1명으로 사세요. 결제는 쿠폰으로 하세요.',
      timeLimitSec: 300,
      hints: [trainBeforeNoonHint, '결제 화면에서 "쿠폰 사용"을 누르세요.'],
      trainGoal: TrainMissionGoal(
        arrival: '부산',
        dayOffset: 2,
        adults: 1,
        children: 1,
        kind: TrainKind.fast,
        departBeforeHour: trainNoonHour,
        pay: PayMethod.coupon,
      ),
    ),
    // 병원
    Mission(
      id: 'hosp1',
      type: BusinessType.hospital,
      level: MissionLevel.easy,
      title: '안과 접수',
      goal: '연습용 숫자로 본인 확인을 하고 안과에 접수하세요.',
      hospitalGoal: HospitalMissionGoal(
        HospitalService.reception,
        departmentId: 'eye',
      ),
      hints: ['처음 화면에서 "진료 접수"를 누르세요.'],
    ),
    Mission(
      id: 'hosp2',
      type: BusinessType.hospital,
      level: MissionLevel.normal,
      title: '진료비 내기',
      goal: '본인 확인 후 오늘 진료비를 수납하세요. 결제는 카드로 하세요.',
      hospitalGoal: HospitalMissionGoal(HospitalService.payment),
      timeLimitSec: 120,
    ),
    Mission(
      id: 'hosp3',
      type: BusinessType.hospital,
      level: MissionLevel.hard,
      title: '어디로 가야 하나',
      goal: '무릎이 아파요. 알맞은 진료과를 찾아 접수하세요.',
      hospitalGoal: HospitalMissionGoal(
        HospitalService.reception,
        departmentId: 'ortho',
      ),
      timeLimitSec: 120,
    ),
    // 패스트푸드 (가게마다 버거가 달라 가게가 정해져 있다)
    Mission(
      id: 'fast1',
      type: BusinessType.fastfood,
      level: MissionLevel.easy,
      title: '불고기버거 단품 포장',
      goal: '불고기버거 단품 1개를 포장해 가세요. 결제는 카드로 하세요.',
      steps: ['불고기버거 단품 1개', '포장해 가세요', '카드로 결제하기'],
      hints: ['버거를 누른 뒤 "단품"을 고르세요.', '결제 화면에서 "카드 결제"를 누르세요.'],
      fastfoodGoal: FastfoodGoal(
        brand: 'lotteria',
        takeOut: true,
        burger: 'bulgogi',
        pay: PayMethod.card,
      ),
    ),
    Mission(
      id: 'fast2',
      type: BusinessType.fastfood,
      level: MissionLevel.normal,
      title: '빅맥 세트 매장',
      goal: '빅맥 세트 1개를 매장에서 드세요. 결제는 휴대폰으로 하세요.',
      steps: [
        '빅맥 세트 1개',
        '사이드와 음료는 그대로(감자튀김, 콜라)',
        '매장에서 드세요',
        '휴대폰으로 결제하기',
      ],
      timeLimitSec: 180,
      hints: [
        '세트를 고르고 사이드와 음료는 바꾸지 마세요.',
        '"라지 세트로 바꾸시겠어요?"는 "아니요"를 누르세요.',
        '결제 화면에서 "휴대폰 결제"를 누르세요.',
      ],
      fastfoodGoal: FastfoodGoal(
        brand: 'mcdonalds',
        takeOut: false,
        burger: 'bigmac',
        set: true,
        side: 'fries',
        drink: 'cola',
        pay: PayMethod.phone,
      ),
    ),
    Mission(
      id: 'fast3',
      type: BusinessType.fastfood,
      level: MissionLevel.hard,
      title: '와퍼 세트 바꿔서 포장',
      goal: '와퍼 세트 1개를 사이드는 치즈스틱, 음료는 사이다로 바꿔서 포장해 가세요. 결제는 쿠폰으로 하세요.',
      steps: [
        '와퍼 세트 1개',
        '사이드 바꾸기 → 치즈스틱',
        '음료 바꾸기 → 사이다',
        '포장해 가세요',
        '쿠폰으로 결제하기',
      ],
      timeLimitSec: 240,
      hints: ['결제 화면에서 "쿠폰 사용"을 누르세요.'],
      fastfoodGoal: FastfoodGoal(
        brand: 'burgerking',
        takeOut: true,
        burger: 'whopper',
        set: true,
        side: 'cheesesticks',
        drink: 'cider',
        pay: PayMethod.coupon,
      ),
    ),
    // 영화관 (상영작은 공공데이터에서 받지만, 여기 미션은 앱에 넣어 둔 영화를 쓴다)
    Mission(
      id: 'cine1',
      type: BusinessType.cinema,
      level: MissionLevel.easy,
      title: "'국제시장' 예매",
      goal: "'국제시장' 오후 3시 20분 상영을 일반 1명으로 예매하세요. 미션 좌석은 C1이에요. 결제는 카드로 하세요.",
      steps: ["'국제시장' 보기", '오후 3시 20분 상영', '일반 1명', 'C1 좌석 고르기', '카드로 결제하기'],
      hints: ['영화를 고른 뒤 상영 시각을 누르세요.', '결제 화면에서 "카드 결제"를 누르세요.'],
      cinemaGoal: CinemaGoal(
        movie: '국제시장',
        time: '15:20',
        adults: 1,
        seats: ['C1'],
        pay: PayMethod.card,
      ),
    ),
    Mission(
      id: 'cine2',
      type: BusinessType.cinema,
      level: MissionLevel.normal,
      title: '부부 영화 나들이',
      goal: "'명량' 낮 12시 50분 상영을 경로 2명으로 예매하세요. 미션 좌석은 F2, F3예요. 결제는 휴대폰으로 하세요.",
      steps: ["'명량' 보기", '오후 12시 50분 상영', '경로 2명', 'F2, F3 좌석 고르기', '휴대폰으로 결제하기'],
      timeLimitSec: 240,
      hints: [
        '인원 화면에서 일반은 0명으로 줄이고 경로를 2명으로 올리세요.',
        '결제 화면에서 "휴대폰 결제"를 누르세요.',
      ],
      cinemaGoal: CinemaGoal(
        movie: '명량',
        time: '12:50',
        seniors: 2,
        seats: ['F2', 'F3'],
        pay: PayMethod.phone,
      ),
    ),
    // 공항: 서버에 못 붙었을 때 쓰는 기본 미션(서버에 넣어 둔 출발편).
    // 서버에 붙으면 airportPresetMissions가 오늘 실제 출발편으로 같은 모양의 미션을 만든다.
    // 본인 확인 방법마다 하나씩(여권 / 예약번호 / 전자항공권 번호). 자리는 키오스크가 정해 준다.
    Mission(
      id: 'air1',
      type: BusinessType.airport,
      level: MissionLevel.easy,
      title: '여권으로 후쿠오카행 체크인',
      goal: '12:40에 후쿠오카 가는 진에어 LJ263편을 체크인하세요. 본인 확인은 여권으로 하세요. 부칠 짐은 없어요.',
      steps: ['진에어 단추 누르기', '여권으로 본인 확인', '후쿠오카 가는 진에어 LJ263편', '부칠 짐 없음'],
      hints: [
        '처음 화면의 항공사 목록에서 진에어 단추를 누르세요.',
        '여권을 펼쳐 사진 면을 아래로 스캐너에 올려놓으세요.',
        '예약 항공편에서 LJ263편을 누르세요. 자리는 체크인할 때 자동으로 정해져요.',
      ],
      airportGoal: AirportGoal(
        flightId: 'LJ263',
        destination: '후쿠오카',
        idMethod: 'passport',
        flight: Flight('LJ263', '진에어', '후쿠오카', '12:40', gate: '235', terminal: 'T2'),
      ),
    ),
    Mission(
      id: 'air2',
      type: BusinessType.airport,
      level: MissionLevel.normal,
      title: '예약번호로 방콕행 체크인',
      goal: '17:20에 방콕 가는 대한항공 KE651편을 체크인하세요. 본인 확인은 예약번호로 하세요. 부칠 짐은 1개예요.',
      steps: ['대한항공 단추 누르기', '예약번호로 본인 확인', '방콕 가는 대한항공 KE651편', '부칠 짐 1개'],
      timeLimitSec: 240,
      hints: [
        '처음 화면의 항공사 목록에서 대한항공 단추를 누르세요.',
        '"예약번호로 찾기"를 눌러 예약 확인증의 예약번호 6자리를 누르세요.',
        '예약 항공편에서 KE651편을 누르세요. 자리는 체크인할 때 자동으로 정해져요.',
      ],
      airportGoal: AirportGoal(
        flightId: 'KE651',
        destination: '방콕',
        bags: 1,
        idMethod: 'booking',
        flight: Flight('KE651', '대한항공', '방콕', '17:20', gate: '248', terminal: 'T2'),
      ),
    ),
    Mission(
      id: 'air3',
      type: BusinessType.airport,
      level: MissionLevel.hard,
      title: '전자항공권으로 다낭행 체크인',
      goal: '20:05에 다낭 가는 티웨이항공 TW251편을 체크인하세요. 본인 확인은 전자항공권 번호로 하세요. 부칠 짐은 2개예요.',
      steps: ['티웨이항공 단추 누르기', '전자항공권 번호로 본인 확인', '다낭 가는 티웨이항공 TW251편', '부칠 짐 2개'],
      timeLimitSec: 300,
      hints: [
        '처음 화면의 항공사 목록에서 티웨이항공 단추를 누르세요.',
        '"전자항공권 번호"를 눌러 예약 확인증의 번호 13자리를 누르세요.',
        '예약 항공편에서 TW251편을 누르세요. 자리는 체크인할 때 자동으로 정해져요.',
      ],
      airportGoal: AirportGoal(
        flightId: 'TW251',
        destination: '다낭',
        bags: 2,
        idMethod: 'eticket',
        flight: Flight('TW251', '티웨이항공', '다낭', '20:05', gate: '126', terminal: 'T1'),
      ),
    ),
  ];

  /// 정해 둔 기차 미션마다 출발역으로 쓸 수 있는 역. 서버 시간표에서 그 도착역으로 가는
  /// 열차가 날마다 낮 12시 전에도 넉넉한 구간만 넣었다(train3는 오전에 빠른 열차가 여러 편 있는 역만).
  static const Map<String, List<String>> trainDepartures = {
    'train1': ['서울', '수원', '동대구', '부산'],
    'train2': ['서울', '수원', '대전', '부산'],
    'train3': ['서울', '대전', '동대구'],
  };

  /// 시험에서 기차 미션의 출발역을 고정할 때 쓴다. null이면 [of]를 부를 때마다 새로 뽑는다.
  static String? pinnedTrainDeparture;

  static final Random _random = Random();
  static final Map<String, String> _lastDeparture = {};

  /// [type] 미션 목록. 기차 미션은 부를 때마다 출발역이 바뀐다(미션마다 바로 전과 다른 역).
  static List<Mission> of(BusinessType type) => [
    for (final m in all)
      if (m.type == type) m.trainGoal == null ? m : _fromAnotherStation(m),
  ];

  static Mission _fromAnotherStation(Mission m) {
    final goal = m.trainGoal!;
    final stations = trainDepartures[m.id];
    if (stations == null) return m;
    var departure = pinnedTrainDeparture;
    if (departure == null) {
      do {
        departure = stations[_random.nextInt(stations.length)];
      } while (departure == _lastDeparture[m.id]);
      _lastDeparture[m.id] = departure;
    }
    if (departure == goal.departure) return m;
    final from = '${goal.departure}에서';
    final to = '$departure에서';
    return Mission(
      id: m.id,
      type: m.type,
      title: m.title.replaceFirst(from, to),
      goal: m.goal.replaceFirst(from, to),
      level: m.level,
      timeLimitSec: m.timeLimitSec,
      hints: m.hints,
      story: m.story,
      steps: m.steps,
      credit: m.credit,
      trainGoal: TrainMissionGoal(
        departure: departure,
        arrival: goal.arrival,
        dayOffset: goal.dayOffset,
        adults: goal.adults,
        children: goal.children,
        seniors: goal.seniors,
        kind: goal.kind,
        departBeforeHour: goal.departBeforeHour,
        departFromHour: goal.departFromHour,
        departTime: goal.departTime,
        pay: goal.pay,
      ),
    );
  }
}
