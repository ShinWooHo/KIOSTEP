import 'dart:math';

import 'package:dio/dio.dart';

import 'auth_repository.dart';
import 'cafe_models.dart';
import 'cafe_repository.dart';
import 'cinema_seat_inventory.dart';
import 'extra_missions.dart';
import 'hospital_missions.dart';
import 'hospital_models.dart';
import 'mission_models.dart';
import 'mission_stats.dart';
import 'mission_tracker.dart';
import 'models.dart';

/// 미션 백엔드(Spring Boot) 연동.
/// F-MS01 미션 결과 저장 / F-MS02 기록 조회 / F-MS03 새 미션 만들기 / F-CR02 오늘의 미션 크레딧.
class MissionRepository {
  MissionRepository({Dio? dio}) : _dio = dio ?? _defaultDio();

  final Dio _dio;

  Future<Mission?> generateMission(
    BusinessType type, {
    bool daily = false,
  }) async => switch (type) {
    // 병원도 서버에서 받아야 기록과 크레딧이 이어진다. 서버에 못 붙으면 앱에 있는 미션을 쓴다.
    BusinessType.hospital =>
      await generateHospitalMission(daily: daily) ??
          hospitalMissionGenerator.next(),
    BusinessType.cafe => await generateCafeMission(daily: daily),
    // 기차도 오늘의 미션으로 받으면 크레딧이 걸린다(F-CR02).
    BusinessType.train => await generateTrainMission(daily: daily),
    BusinessType.fastfood ||
    BusinessType.cinema ||
    BusinessType.airport => await generateExtraMission(type, daily: daily),
  };

  /// F-MS03 서버가 새로 만든 패스트푸드·영화관·공항 미션. 서버에 못 붙으면 null.
  /// [daily]가 true이고 로그인한 회원이면 그 회원의 오늘의 미션이 되어, 해내면 크레딧을 받는다.
  Future<Mission?> generateExtraMission(
    BusinessType type, {
    bool daily = false,
  }) async {
    final memberId = AuthRepository.current?.memberId;
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/missions/generate',
        queryParameters: {
          'businessType': type.name,
          if (type == BusinessType.cinema) 'cinemaSeats': true,
          'memberId': ?memberId,
          if (daily) 'daily': true,
        },
      );
      return generatedExtraMissionFromJson(type, res.data!);
    } catch (_) {
      return null;
    }
  }

  /// F-P01 공항 키오스크에 보여 줄 오늘의 출발편(인천공항 공공데이터).
  /// [lang]은 키오스크 화면 언어(K 국문, E 영문, J 일문, C 중문)로, 목적지·항공사 이름이 그 언어로 온다.
  /// 서버에 못 붙으면 앱에 넣어 둔 목록.
  Future<List<Flight>> fetchFlights({String lang = 'K'}) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/api/airport/flights',
        queryParameters: {'lang': lang},
      );
      final list = [
        for (final f in res.data!) Flight.fromJson(f as Map<String, dynamic>),
      ];
      return list.isEmpty ? builtinFlights : list;
    } catch (_) {
      return builtinFlights;
    }
  }

  /// F-V01 영화관 키오스크에 보여 줄 상영작(KOBIS 박스오피스 공공데이터)과 상영 시각.
  /// 서버에 못 붙으면 앱에 넣어 둔 목록.
  Future<(List<Movie>, List<String>)> fetchMovies() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/cinema/movies');
      final movies = [
        for (final m in res.data!['movies'] as List)
          Movie.fromJson(m as Map<String, dynamic>),
      ];
      final times = (res.data!['times'] as List?)?.cast<String>() ?? const <String>[];
      if (movies.isEmpty) return (builtinMovies, builtinShowTimes);
      return (movies, times.isEmpty ? builtinShowTimes : times);
    } catch (_) {
      return (builtinMovies, builtinShowTimes);
    }
  }

  static Dio _defaultDio() => Dio(
    BaseOptions(
      baseUrl: CafeRepository.baseUrl,
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  /// F-MS01 채점 결과를 서버에 남긴다. 서버에 못 붙으면 null(화면은 그대로 진행한다).
  /// 크레딧이 걸린 오늘의 미션을 해냈으면 서버가 주문을 다시 확인해 크레딧을 주고,
  /// 그 결과([MissionCredit])를 돌려준다. 크레딧과 상관없는 결과면 [MissionCredit.none].
  Future<MissionCredit?> saveResult({
    required Mission mission,
    required MissionGrade grade,
    int? cafeOrderId,
    TrainBookingDraft? trainTicket,
    HospitalVisit? hospitalVisit,
    String? answer,
    PayMethod? pay,
    List<MissionStepRecord> steps = const [],
  }) async {
    final ticket = trainTicket == null ? null : _trainTicketJson(trainTicket);
    final visit = hospitalVisit == null
        ? null
        : _hospitalVisitJson(hospitalVisit);
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/missions/results',
        data: {
          'memberId': AuthRepository.current?.memberId,
          'missionId': mission.id,
          'businessType': mission.type.name,
          'success': grade.success,
          'elapsedSec': grade.elapsedSec,
          // 서버가 줄마다 하나씩 세므로 줄바꿈으로 잇는다.
          'failReason': grade.success ? null : grade.reasons.join('\n'),
          'cafeOrderId': cafeOrderId,
          'train': ?ticket,
          'hospital': ?visit,
          // 패스트푸드·영화관·공항에서 한 일. 서버가 미션의 정답과 글자 그대로 견준다.
          'answer': ?answer,
          // 카페 미션에서 고른 결제 방법. 서버가 미션의 결제 방법과 견준다.
          'pay': ?pay?.code,
          // 시작할 때 고르지 않고, 실제로 마이크를 썼는지로 정한다.
          'inputMode': inputModeOf(steps).code,
          'steps': [for (final s in steps) s.toJson()],
          // 기록 화면에 보여 줄 미션 내용. 서버가 받는 길이(제목 100자, 목표 300자)에 맞춰 자른다.
          'missionTitle': mission.title.length > 100
              ? mission.title.substring(0, 100)
              : mission.title,
          'missionGoal': mission.goal.length > 300
              ? mission.goal.substring(0, 300)
              : mission.goal,
          'placeName': mission.placeName,
        },
      );
      return switch (res.data?['credit']) {
        'EARNED' => MissionCredit.earned,
        'ALREADY_TODAY' => MissionCredit.alreadyToday,
        'NOT_VERIFIED' => MissionCredit.notVerified,
        _ => MissionCredit.none,
      };
    } catch (_) {
      return null;
    }
  }

  /// F-MS03 서버(AI)가 새로 만든 카페 미션. 부를 때마다 다른 미션이 온다(카페도 서버가 고른다).
  /// 서버에 못 붙으면 null(호출부가 정해 둔 미션을 대신 쓴다).
  /// [daily]가 true이고 로그인한 회원이면 그 회원의 오늘의 미션이 되어, 해내면 크레딧을 받는다.
  Future<Mission?> generateCafeMission({bool daily = false}) async {
    final memberId = AuthRepository.current?.memberId;
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/missions/generate',
        queryParameters: {
          'businessType': 'cafe',
          'memberId': ?memberId,
          if (daily) 'daily': true,
        },
        // 서버가 AI 답을 기다리는 시간(15초)보다 조금 길게 잡는다.
        options: Options(receiveTimeout: const Duration(seconds: 20)),
      );
      return generatedCafeMissionFromJson(res.data!);
    } catch (_) {
      return null;
    }
  }

  /// 병원 미션에서 한 일을 서버에 보낼 모양으로 바꾼다. 서버가 미션의 정답,
  /// 회원의 생년월일과 다시 맞춰 본다. 누른 생년월일은 맞춰 보기만 하고 서버에 남지 않는다.
  /// 본인 확인을 하지 않았으면 null.
  static Map<String, dynamic>? _hospitalVisitJson(HospitalVisit v) {
    final yy = v.birthYy;
    if (yy == null) return null;
    return {
      'service': v.service.name,
      'reserved': v.hasReservation,
      'departmentId': v.department?.id,
      'birthYy': yy,
      if (v.birth.length == 6) 'birth': v.birth,
    };
  }

  /// F-MS03 서버가 새로 만든 병원 미션. 부를 때마다 다른 미션이 온다.
  /// 서버에 못 붙으면 null(호출부가 앱에 있는 미션을 대신 쓴다).
  /// [daily]가 true이고 로그인한 회원이면 그 회원의 오늘의 미션이 되어, 해내면 크레딧을 받는다.
  Future<Mission?> generateHospitalMission({bool daily = false}) async {
    final memberId = AuthRepository.current?.memberId;
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/missions/generate',
        queryParameters: {
          'businessType': 'hospital',
          'memberId': ?memberId,
          if (daily) 'daily': true,
        },
      );
      return generatedHospitalMissionFromJson(res.data!);
    } catch (_) {
      return null;
    }
  }

  /// 기차 미션에서 산 표를 서버에 보낼 모양으로 바꾼다. 서버가 미션의 정답과 다시 맞춰 본다.
  /// 표를 다 고르지 않았으면 null.
  static Map<String, dynamic>? _trainTicketJson(TrainBookingDraft d) {
    final arrival = d.arrival;
    final date = d.date;
    final train = d.train;
    if (arrival == null || date == null || train == null) return null;
    String two(int n) => n.toString().padLeft(2, '0');
    return {
      'departure': d.departure?.name,
      'arrival': arrival.name,
      'date': '${date.year}-${two(date.month)}-${two(date.day)}',
      'adults': d.adults,
      'children': d.children,
      'seniors': d.seniors,
      'kind': d.kind?.name,
      'departHour': int.tryParse(train.departTime.split(':').first) ?? 23,
      'departTime': train.departTime,
      // 고른 결제 방법(card | phone | coupon). 미션이 정한 방법과 같아야 한다.
      'pay': d.payMethod?.code,
    };
  }

  /// F-MS03 서버(AI)가 새로 만든 기차 미션. 부를 때마다 다른 미션이 온다.
  /// 서버에 못 붙으면 null(호출부가 정해 둔 미션을 대신 쓴다).
  /// [daily]가 true이고 로그인한 회원이면 그 회원의 오늘의 미션이 되어, 해내면 크레딧을 받는다.
  Future<Mission?> generateTrainMission({bool daily = false}) async {
    final memberId = AuthRepository.current?.memberId;
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/missions/generate',
        queryParameters: {
          'businessType': 'train',
          'memberId': ?memberId,
          if (daily) 'daily': true,
        },
        // 서버가 AI 답을 기다리는 시간(15초)보다 조금 길게 잡는다.
        options: Options(receiveTimeout: const Duration(seconds: 20)),
      );
      return generatedTrainMissionFromJson(res.data!);
    } catch (_) {
      return null;
    }
  }

  /// F-MS02 한 회원의 미션 기록(최근 것부터). 서버에 못 붙으면 null.
  Future<List<MissionRecord>?> fetchResults(int memberId) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/api/missions/results',
        queryParameters: {'memberId': memberId},
      );
      return res.data!
          .map((e) => MissionRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// F-MS04 한 회원의 미션 통계. [type]이 null이면 모든 업종을 합친다.
  /// 서버에 못 붙으면 null.
  Future<MissionStats?> fetchStats(int memberId, {BusinessType? type}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/api/missions/stats',
        queryParameters: {
          'memberId': memberId,
          if (type != null) 'businessType': type.name,
        },
      );
      return MissionStats.fromJson(res.data!);
    } catch (_) {
      return null;
    }
  }
}

/// F-CR02 미션 결과를 보냈을 때 크레딧이 어떻게 됐는지.
enum MissionCredit {
  /// 크레딧과 상관없는 결과(오늘의 미션이 아니거나 실패)
  none,

  /// 크레딧을 받았다
  earned,

  /// 오늘은 이미 받았다
  alreadyToday,

  /// 나이 확인이 안 됐거나 일주일이 지나 받지 못했다
  notVerified,
}

/// 서버가 만든 미션의 번호는 이 말로 시작한다(예: ai-cafe-1795354164, ai-train-1795354164).
const String generatedMissionIdPrefix = 'ai-';

/// F-MS03 응답을 앱의 [Mission]으로 바꾼다. 정답(채점 기준)까지 함께 담긴다.
Mission generatedCafeMissionFromJson(Map<String, dynamic> json) {
  final lines = json['lines'] as List;
  final takeOut = json['dining'] == 'TAKE_OUT';
  // 결제 방법을 보내지 않는 예전 서버의 미션은 아무 방법으로 내도 된다.
  final pay = PayMethod.byCode(json['pay']);
  return Mission(
    id: json['id'] as String,
    type: BusinessType.cafe,
    title: json['title'] as String,
    goal: json['goal'] as String,
    story: json['situation'] as String?,
    cafeBrand: json['brand'] as String?,
    credit: json['credit'] as int? ?? 0,
    // 한 줄 글이 모든 메뉴에 있을 때만 목록으로 보여 준다(없으면 goal 문장을 쓴다).
    steps: lines.every((l) => l['text'] is String)
        ? [
            for (final l in lines) l['text'] as String,
            takeOut ? '포장해 가세요' : '매장에서 드세요',
            ?pay?.missionStep,
          ]
        : const [],
    level: switch (json['level']) {
      'hard' => MissionLevel.hard,
      'normal' => MissionLevel.normal,
      _ => MissionLevel.easy,
    },
    timeLimitSec: json['timeLimitSec'] as int?,
    hints: [for (final h in json['hints'] as List? ?? const []) h as String],
    cafeGoal: CafeMissionGoal(
      dining: switch (json['dining']) {
        'TAKE_OUT' => DiningOption.takeOut,
        'DINE_IN' => DiningOption.dineIn,
        _ => null,
      },
      lines: [
        for (final l in lines)
          CafeMissionLine(
            l['menuItemId'] as String,
            l['menuName'] as String,
            l['quantity'] as int,
            temperature: switch (l['temperature']) {
              'hot' => Temperature.hot,
              'iced' => Temperature.iced,
              _ => null,
            },
          ),
      ],
      pay: pay,
    ),
  );
}

CinemaGoal _cinemaGoalFromSpec(String id, Map<String, dynamic> spec) {
  final adults = spec['adults'] as int? ?? 0;
  final teens = spec['teens'] as int? ?? 0;
  final seniors = spec['seniors'] as int? ?? 0;
  final people = adults + teens + seniors;
  final supplied = spec['seats'] as List?;
  // 좌석이 없는 기존 미션도 같은 미션 번호로 다시 열면 같은 자리를 안내한다.
  final seed = id.codeUnits.fold<int>(0, (value, c) => (31 * value + c) & 0x7fffffff);
  final seats = supplied == null
      ? CinemaSeatInventory.adjacentSeats(people, Random(seed))
      : supplied.cast<String>().toList();
  if (!CinemaSeatInventory.isConsecutive(seats, people)) {
    throw const FormatException('미션에 지정된 좌석과 예매 인원이 맞지 않아요.');
  }
  return CinemaGoal(
    movie: spec['movie'] as String,
    time: spec['time'] as String,
    showDate: spec['showDate'] as String?,
    hall: spec['hall'] as int?,
    totalPrice: spec['totalPrice'] as int?,
    adults: adults,
    teens: teens,
    seniors: seniors,
    seats: seats,
    serverChecksSeats: supplied != null,
    // 결제 방법을 보내지 않는 예전 서버의 미션은 아무 방법으로 내도 된다.
    pay: PayMethod.byCode(spec['pay']),
  );
}

/// F-MS03 패스트푸드·영화관·공항 미션 응답을 앱의 [Mission]으로 바꾼다.
/// 정답 값은 응답의 extra.spec에 업종마다 다른 이름으로 들어 있다.
Mission generatedExtraMissionFromJson(
  BusinessType type,
  Map<String, dynamic> json,
) {
  final extra = json['extra'] as Map<String, dynamic>;
  final spec = extra['spec'] as Map<String, dynamic>;
  final cinemaGoal = type == BusinessType.cinema
      ? _cinemaGoalFromSpec(json['id'] as String, spec) : null;
  var goalText = json['goal'] as String;
  final steps = [for (final t in extra['texts'] as List? ?? const []) t as String];
  if (cinemaGoal != null) {
    final seats = cinemaGoal.seats;
    final labels = seats.join(', ');
    if (!seats.every(goalText.contains)) goalText = '$goalText 지정 좌석은 $labels입니다.';
    if (!steps.any((text) => seats.every(text.contains))) {
      steps.removeWhere((text) => RegExp(r'^자리\s*\d+개\s*고르기$').hasMatch(text));
      steps.add('$labels 좌석 고르기');
    }
  }
  return Mission(
    id: json['id'] as String,
    type: type,
    title: json['title'] as String,
    goal: goalText,
    story: json['situation'] as String?,
    credit: json['credit'] as int? ?? 0,
    steps: steps,
    level: switch (json['level']) {
      'hard' => MissionLevel.hard,
      'normal' => MissionLevel.normal,
      _ => MissionLevel.easy,
    },
    timeLimitSec: json['timeLimitSec'] as int?,
    hints: [for (final h in json['hints'] as List? ?? const []) h as String],
    fastfoodGoal: type != BusinessType.fastfood
        ? null
        : FastfoodGoal(
            brand: spec['brand'] as String,
            takeOut: spec['dining'] == 'TAKE_OUT',
            burger: spec['burger'] as String,
            set: spec['set'] as bool? ?? false,
            side: spec['side'] as String?,
            drink: spec['drink'] as String?,
            // 결제 방법을 보내지 않는 예전 서버의 미션은 아무 방법으로 내도 된다.
            pay: PayMethod.byCode(spec['pay']),
          ),
    cinemaGoal: cinemaGoal,
    airportGoal: type != BusinessType.airport
        ? null
        : AirportGoal(
            flightId: spec['flightId'] as String,
            destination: spec['destination'] as String,
            seat: spec['seat'] as String?,
            bags: spec['bags'] as int? ?? 0,
            idMethod: spec['idMethod'] as String?,
            booking: spec['bookingRef'] == null || spec['eticketNo'] == null
                ? null
                : AirportBooking(
                    spec['bookingRef'] as String,
                    spec['eticketNo'] as String,
                  ),
            flight: spec['departTime'] == null
                ? null
                : Flight(
                    spec['flightId'] as String,
                    spec['airline'] as String? ?? '',
                    spec['destination'] as String,
                    spec['departTime'] as String,
                    gate: spec['gate'] as String? ?? '',
                    terminal: spec['terminal'] as String? ?? '',
                    fromPublicData: spec['source'] == 'incheon',
                  ),
          ),
  );
}

/// F-MS03 병원 미션 응답을 앱의 [Mission]으로 바꾼다. 정답(채점 기준)까지 함께 담긴다.
/// 앱이 모르는 업무가 오면 오류가 나고, 부른 쪽이 앱에 있는 미션을 대신 쓴다.
Mission generatedHospitalMissionFromJson(Map<String, dynamic> json) {
  final hospital = json['hospital'] as Map<String, dynamic>;
  return Mission(
    id: json['id'] as String,
    type: BusinessType.hospital,
    title: json['title'] as String,
    goal: json['goal'] as String,
    story: json['situation'] as String?,
    credit: json['credit'] as int? ?? 0,
    steps: [
      for (final t in hospital['texts'] as List? ?? const []) t as String,
    ],
    level: switch (json['level']) {
      'hard' => MissionLevel.hard,
      'normal' => MissionLevel.normal,
      _ => MissionLevel.easy,
    },
    timeLimitSec: json['timeLimitSec'] as int?,
    hints: [for (final h in json['hints'] as List? ?? const []) h as String],
    hospitalGoal: HospitalMissionGoal(
      HospitalService.values.byName(hospital['service'] as String),
      reserved: hospital['reserved'] as bool? ?? false,
      departmentId: hospital['departmentId'] as String?,
    ),
  );
}

/// F-MS03 기차 미션 응답을 앱의 [Mission]으로 바꾼다. 정답(채점 기준)까지 함께 담긴다.
Mission generatedTrainMissionFromJson(Map<String, dynamic> json) {
  final train = json['train'] as Map<String, dynamic>;
  return Mission(
    id: json['id'] as String,
    type: BusinessType.train,
    title: json['title'] as String,
    goal: json['goal'] as String,
    story: json['situation'] as String?,
    credit: json['credit'] as int? ?? 0,
    steps: [for (final t in train['texts'] as List? ?? const []) t as String],
    level: switch (json['level']) {
      'hard' => MissionLevel.hard,
      'normal' => MissionLevel.normal,
      _ => MissionLevel.easy,
    },
    timeLimitSec: json['timeLimitSec'] as int?,
    hints: [for (final h in json['hints'] as List? ?? const []) h as String],
    trainGoal: TrainMissionGoal(
      arrival: train['arrival'] as String,
      dayOffset: train['dayOffset'] as int,
      adults: train['adults'] as int,
      children: train['children'] as int,
      seniors: train['seniors'] as int,
      kind: switch (train['kind']) {
        'fast' => TrainKind.fast,
        'normal' => TrainKind.normal,
        _ => null,
      },
      departBeforeHour: train['departBeforeHour'] as int?,
      // "몇 시 이후"를 보내지 않는 예전 서버의 미션에는 그 조건이 없다.
      departFromHour: train['departFromHour'] as int?,
      // 출발역을 보내지 않는 예전 서버의 미션은 서울에서 떠난다.
      departure: train['departure'] as String? ?? '서울',
      departTime: train['departTime'] as String?,
      // 결제 방법을 보내지 않는 예전 서버의 미션은 아무 방법으로 내도 된다.
      pay: PayMethod.byCode(train['pay']),
    ),
  );
}

/// 서버에 저장된 미션 기록 한 건.
class MissionRecord {
  const MissionRecord({
    required this.missionId,
    required this.success,
    required this.elapsedSec,
    required this.createdAt,
    this.failReason,
    this.type,
    this.title,
    this.goal,
    this.placeName,
    this.inputMode,
    this.steps = const [],
  });

  final String missionId;
  final bool success;
  final int elapsedSec;

  /// 미션을 끝낸 날짜와 시간.
  final DateTime createdAt;
  final String? failReason;

  /// 업종(기차, 패스트푸드 등). 모르는 값이면 null.
  final BusinessType? type;

  /// 미션 제목과 목표 문장, 가게 이름. 예전 기록에는 없다(null).
  final String? title;
  final String? goal;
  final String? placeName;

  /// 말로 했는지 버튼으로 했는지. 모르면 null.
  final InputMode? inputMode;

  /// 단계별 기록(1단계부터). 예전 기록에는 없다.
  final List<MissionRecordStep> steps;

  factory MissionRecord.fromJson(Map<String, dynamic> json) => MissionRecord(
    missionId: json['missionId'] as String,
    success: json['success'] as bool,
    elapsedSec: json['elapsedSec'] as int,
    createdAt: DateTime.parse(json['createdAt'] as String),
    failReason: json['failReason'] as String?,
    type: BusinessType.values
        .where((t) => t.name == json['businessType'])
        .firstOrNull,
    title: json['missionTitle'] as String?,
    goal: json['missionGoal'] as String?,
    placeName: json['placeName'] as String?,
    inputMode: InputMode.values
        .where((m) => m.code == json['inputMode'])
        .firstOrNull,
    steps: [
      for (final s in json['steps'] as List? ?? const [])
        MissionRecordStep.fromJson(s as Map<String, dynamic>),
    ],
  );
}

/// 미션 기록 한 건 안의 한 단계.
class MissionRecordStep {
  const MissionRecordStep({
    required this.name,
    required this.durationMs,
    this.mistakes = 0,
    this.touches = 0,
    this.voiceTry = 0,
    this.voiceOk = 0,
  });

  /// 단계 이름(예: 메뉴, 결제, 도착역).
  final String name;

  /// 이 단계에 머문 시간(밀리초).
  final int durationMs;

  /// 실수(뒤로 가기, 채점에서 틀린 항목).
  final int mistakes;

  /// 화면을 누른 횟수.
  final int touches;

  /// 말로 해 본 횟수와 그중 알아들은 횟수.
  final int voiceTry;
  final int voiceOk;

  factory MissionRecordStep.fromJson(Map<String, dynamic> json) =>
      MissionRecordStep(
        name: json['name'] as String,
        durationMs: json['durationMs'] as int? ?? 0,
        mistakes: json['mistakeCount'] as int? ?? 0,
        touches: json['touchCount'] as int? ?? 0,
        voiceTry: json['voiceTry'] as int? ?? 0,
        voiceOk: json['voiceOk'] as int? ?? 0,
      );
}