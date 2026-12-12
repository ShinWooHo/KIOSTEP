import 'dart:math';

import 'extra_missions.dart';
import 'mission_models.dart';
import 'mock/mock_missions.dart';
import 'models.dart';

/// 공항 기본 미션 번호. 본인 확인 방법마다 하나씩이다.
const airportPassportPreset = 'air1';
const airportBookingPreset = 'air2';
const airportEticketPreset = 'air3';

/// 국내 항공사를 먼저 고른다(편명 앞 두 글자). 키오스크 첫 화면에도 이 순서로 나온다.
const _domestic = ['KE', 'OZ', '7C', 'LJ', 'TW', 'BX', 'RS', 'ZE'];

/// 미션을 받고 조금 뒤에 해도 체크인이 끝나 있지 않게, 출발까지 이만큼 남은 편을 고른다(서버와 같다).
const _roomy = Duration(hours: 3);

/// F-P01 공항 기본 미션 3개를 오늘 실제 출발편(인천공항 공공데이터)으로 만든다.
///
/// 실제 셀프 체크인 키오스크의 본인 확인 방법 세 가지를 하나씩 연습한다.
/// - 쉬움: 여권을 스캐너에 올려놓기, 부칠 짐 없음
/// - 보통: 예약 확인증의 예약번호 6자리 누르기, 부칠 짐 1개
/// - 어려움: 예약 확인증의 전자항공권 번호 13자리 누르기, 부칠 짐 2개
///
/// 자리는 체크인할 때 키오스크가 정해 주므로 미션이 자리를 정하지 않는다.
/// 서버에 못 붙어 공공데이터가 없으면 앱에 넣어 둔 미션을 그대로 쓴다.
List<Mission> airportPresetMissions(List<Flight> flights, DateTime now) {
  final real = [
    for (final f in flights)
      if (f.fromPublicData && f.airline.isNotEmpty) f,
  ];
  if (real.isEmpty) return MockMissions.of(BusinessType.airport);

  final nowMin = now.hour * 60 + now.minute;
  final fromMin = nowMin + _roomy.inMinutes;
  int minutesOf(Flight f) =>
      int.parse(f.departTime.substring(0, 2)) * 60 +
      int.parse(f.departTime.substring(3, 5));
  // 밤이 깊어 3시간 뒤가 내일이면 남은 편이 적으니 모두에서 고른다.
  final roomy = fromMin >= 24 * 60
      ? real
      : [
          for (final f in real)
            if (minutesOf(f) >= fromMin) f,
        ];
  final pool = roomy.isEmpty ? real : roomy;

  // 같은 날에는 목록을 다시 열어도 같은 편이 나오게 날짜로 섞는다.
  final random = Random(now.year * 10000 + now.month * 100 + now.day);
  String code(Flight f) => f.flightId.substring(0, 2);
  final airlines = <String>[
    for (final c in _domestic)
      if (pool.any((f) => code(f) == c)) c,
  ]..shuffle(random);
  // 국내 항공사가 셋이 안 되면 다른 항공사로 채운다.
  for (final f in pool) {
    if (airlines.length >= 3) break;
    if (!airlines.contains(code(f))) airlines.add(code(f));
  }
  final picked = <Flight>[];
  for (final c in airlines.take(3)) {
    final options = [
      for (final f in pool)
        if (code(f) == c) f,
    ];
    picked.add(options[random.nextInt(options.length)]);
  }
  // 항공사가 셋이 안 되면 남은 편으로 채운다.
  for (final f in pool) {
    if (picked.length >= 3) break;
    if (!picked.contains(f)) picked.add(f);
  }
  if (picked.length < 3) return MockMissions.of(BusinessType.airport);

  return [
    airportMission(airportPassportPreset, picked[0], MissionLevel.easy),
    airportMission(airportBookingPreset, picked[1], MissionLevel.normal),
    airportMission(airportEticketPreset, picked[2], MissionLevel.hard),
  ];
}

/// [flight]를 체크인하는 미션 하나. [level]이 본인 확인 방법과 부칠 짐 수를 정한다.
Mission airportMission(String id, Flight flight, MissionLevel level) {
  final (idMethod, bags, limit) = switch (level) {
    MissionLevel.easy => ('passport', 0, null),
    MissionLevel.normal => ('booking', 1, 240),
    MissionLevel.hard => ('eticket', 2, 300),
  };
  final airline = flight.airline;
  final dest = flight.destination;
  final bagText = bags == 0 ? '부칠 짐은 없어요.' : '부칠 짐은 $bags개예요.';
  final (title, idGoal, idStep, idHint) = switch (idMethod) {
    'booking' => (
      '예약번호로 $dest행 체크인',
      '본인 확인은 예약번호로 하세요.',
      '예약번호로 본인 확인',
      '"예약번호로 찾기"를 눌러 예약 확인증의 예약번호 6자리를 누르세요.',
    ),
    'eticket' => (
      '전자항공권으로 $dest행 체크인',
      '본인 확인은 전자항공권 번호로 하세요.',
      '전자항공권 번호로 본인 확인',
      '"전자항공권 번호"를 눌러 예약 확인증의 번호 13자리를 누르세요.',
    ),
    _ => (
      '여권으로 $dest행 체크인',
      '본인 확인은 여권으로 하세요.',
      '여권으로 본인 확인',
      '여권을 펼쳐 사진 면을 아래로 스캐너에 올려놓으세요.',
    ),
  };
  return Mission(
    id: id,
    type: BusinessType.airport,
    level: level,
    title: title,
    goal:
        '${flight.departTime}에 $dest 가는 $airline ${flight.flightId}편을 체크인하세요. $idGoal $bagText',
    steps: [
      '$airline 단추 누르기',
      idStep,
      '$dest 가는 $airline ${flight.flightId}편',
      bags == 0 ? '부칠 짐 없음' : '부칠 짐 $bags개',
    ],
    hints: [
      '처음 화면의 항공사 목록에서 $airline 단추를 누르세요.',
      idHint,
      '예약 항공편에서 ${flight.flightId}편을 누르세요. 자리는 체크인할 때 자동으로 정해져요.',
    ],
    timeLimitSec: limit,
    airportGoal: AirportGoal(
      flightId: flight.flightId,
      destination: dest,
      bags: bags,
      idMethod: idMethod,
      flight: flight,
    ),
  );
}
