import '../cafe_models.dart';
import '../hospital_models.dart';
import '../mission_models.dart';
import '../models.dart';

/// 정해 둔 미션 목록. 카페 미션은 카페마다 하나씩 있고, 그 카페의 실제 메뉴로 채점한다.
class MockMissions {
  MockMissions._();

  static const all = [
    // 카페
    Mission(
      id: 'cafe1', type: BusinessType.cafe, level: MissionLevel.easy,
      title: '아메리카노 한 잔',
      goal: '따뜻한 아메리카노 1잔을 매장에서 먹고 가게 주문하세요.',
      hints: ['처음에 "매장에서 먹어요"를 고르세요.', '커피 탭에서 아메리카노를 찾으세요.'],
      cafeBrand: 'mega',
      cafeGoal: CafeMissionGoal(dining: DiningOption.dineIn, lines: [
        CafeMissionLine('mega-americano', '아메리카노', 1, temperature: Temperature.hot),
      ]),
    ),
    Mission(
      id: 'cafe2', type: BusinessType.cafe, level: MissionLevel.normal,
      title: '손주와 함께',
      goal: '차가운 카페라떼 1잔과 딸기라떼 1잔을 포장 주문하세요.',
      timeLimitSec: 180,
      cafeBrand: 'compose',
      cafeGoal: CafeMissionGoal(dining: DiningOption.takeOut, lines: [
        CafeMissionLine('compose-latte', '카페라떼', 1, temperature: Temperature.iced),
        CafeMissionLine('compose-strawberry', '딸기라떼', 1),
      ]),
    ),
    Mission(
      id: 'cafe3', type: BusinessType.cafe, level: MissionLevel.hard,
      title: '친구들 몫까지',
      goal: '유자티 2잔, 빽사이즈 아메리카노 1잔, 사라다빵 1개를 주문하세요.',
      timeLimitSec: 240,
      hints: ['빽사이즈 아메리카노는 커피 탭에 따로 있어요.', '사라다빵은 디저트 탭에 있어요.'],
      cafeBrand: 'paik',
      cafeGoal: CafeMissionGoal(lines: [
        CafeMissionLine('paik-yuja', '유자티', 2),
        CafeMissionLine('paik-big-americano', '빽사이즈 아메리카노(ICED)', 1),
        CafeMissionLine('paik-salad-bread', '사라다빵', 1),
      ]),
    ),
    // 기차 (연습에서는 늘 서울역에서 출발한다)
    Mission(
      id: 'train1', type: BusinessType.train, level: MissionLevel.easy,
      title: '서울에서 대전까지',
      goal: '내일 대전 가는 기차표를 어른 1명으로 사세요.',
      hints: ['처음 화면에서 "승차권 사기"를 누르세요.', '날짜 화면에서 "내일"을 누르세요.'],
      trainGoal: TrainMissionGoal(arrival: '대전', dayOffset: 1, adults: 1),
    ),
    Mission(
      id: 'train2', type: BusinessType.train, level: MissionLevel.normal,
      title: '부부 여행',
      goal: '내일 동대구 가는 기차표를 경로 2명으로 사세요.',
      timeLimitSec: 240,
      hints: ['인원 화면에서 어른은 0명, 경로는 2명으로 바꾸세요.'],
      trainGoal: TrainMissionGoal(arrival: '동대구', dayOffset: 1, seniors: 2),
    ),
    Mission(
      id: 'train3', type: BusinessType.train, level: MissionLevel.hard,
      title: '오전 KTX 타기',
      goal: '모레 부산 가는 오전 11시 전 빠른 열차를 어른 1명·어린이 1명으로 사세요.',
      timeLimitSec: 300,
      trainGoal: TrainMissionGoal(
        arrival: '부산', dayOffset: 2, adults: 1, children: 1,
        kind: TrainKind.fast, departBeforeHour: 11,
      ),
    ),
    // 병원
    Mission(
      id: 'hosp1', type: BusinessType.hospital, level: MissionLevel.easy,
      title: '안과 접수',
      goal: '연습용 숫자로 본인 확인을 하고 안과에 접수하세요.',
      hospitalGoal: HospitalMissionGoal(HospitalService.reception, departmentId: 'eye'),
      hints: ['처음 화면에서 "진료 접수"를 누르세요.'],
    ),
    Mission(
      id: 'hosp2', type: BusinessType.hospital, level: MissionLevel.normal,
      title: '진료비 내기',
      goal: '본인 확인 후 오늘 진료비를 수납하세요.',
      hospitalGoal: HospitalMissionGoal(HospitalService.payment),
      timeLimitSec: 120,
    ),
    Mission(
      id: 'hosp3', type: BusinessType.hospital, level: MissionLevel.hard,
      title: '어디로 가야 하나',
      goal: '무릎이 아파요. 알맞은 진료과를 찾아 접수하세요.',
      hospitalGoal: HospitalMissionGoal(HospitalService.reception, departmentId: 'ortho'),
      timeLimitSec: 120,
    ),
  ];

  static List<Mission> of(BusinessType type) =>
      all.where((m) => m.type == type).toList();
}
