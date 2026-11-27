import 'package:dio/dio.dart';

import 'auth_repository.dart';
import 'cafe_models.dart';
import 'cafe_repository.dart';
import 'mission_models.dart';
import 'mission_stats.dart';
import 'mission_tracker.dart';
import 'models.dart';

/// 미션 백엔드(Spring Boot) 연동.
/// F-MS01 미션 결과 저장 / F-MS02 기록 조회 / F-MS03 새 미션 만들기.
class MissionRepository {
  MissionRepository({Dio? dio}) : _dio = dio ?? _defaultDio();

  final Dio _dio;

  static Dio _defaultDio() => Dio(
    BaseOptions(
      baseUrl: CafeRepository.baseUrl,
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  /// F-MS01 채점 결과를 서버에 남긴다. 저장됐으면 true.
  /// 서버에 못 붙어도 화면은 그대로 진행한다(결과는 화면에만 보인다).
  Future<bool> saveResult({
    required Mission mission,
    required MissionGrade grade,
    int? cafeOrderId,
    List<MissionStepRecord> steps = const [],
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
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
          'inputMode': currentInputMode?.code,
          'steps': [for (final s in steps) s.toJson()],
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// F-MS03 서버(AI)가 새로 만든 카페 미션. 부를 때마다 다른 미션이 온다.
  /// 서버에 못 붙으면 null(호출부가 정해 둔 미션을 대신 쓴다).
  Future<Mission?> generateCafeMission() async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/missions/generate',
        queryParameters: {'businessType': 'cafe'},
        // 서버가 AI 답을 기다리는 시간(15초)보다 조금 길게 잡는다.
        options: Options(receiveTimeout: const Duration(seconds: 20)),
      );
      return generatedCafeMissionFromJson(res.data!);
    } catch (_) {
      return null;
    }
  }

  /// F-MS03 서버(AI)가 새로 만든 기차 미션. 부를 때마다 다른 미션이 온다.
  /// 서버에 못 붙으면 null(호출부가 정해 둔 미션을 대신 쓴다).
  Future<Mission?> generateTrainMission() async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/missions/generate',
        queryParameters: {'businessType': 'train'},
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

/// 서버가 만든 미션의 번호는 이 말로 시작한다(예: ai-cafe-1795354164, ai-train-1795354164).
const String generatedMissionIdPrefix = 'ai-';

/// F-MS03 응답을 앱의 [Mission]으로 바꾼다. 정답(채점 기준)까지 함께 담긴다.
Mission generatedCafeMissionFromJson(Map<String, dynamic> json) {
  final lines = json['lines'] as List;
  final takeOut = json['dining'] == 'TAKE_OUT';
  return Mission(
    id: json['id'] as String,
    type: BusinessType.cafe,
    title: json['title'] as String,
    goal: json['goal'] as String,
    story: json['situation'] as String?,
    // 한 줄 글이 모든 메뉴에 있을 때만 목록으로 보여 준다(없으면 goal 문장을 쓴다).
    steps: lines.every((l) => l['text'] is String)
        ? [
      for (final l in lines) l['text'] as String,
      takeOut ? '포장해 가세요' : '매장에서 드세요',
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
            size: switch (l['size']) {
              'large' => CupSize.large,
              'regular' => CupSize.regular,
              _ => null,
            },
          ),
      ],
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
  });

  final String missionId;
  final bool success;
  final int elapsedSec;
  final DateTime createdAt;
  final String? failReason;

  factory MissionRecord.fromJson(Map<String, dynamic> json) => MissionRecord(
    missionId: json['missionId'] as String,
    success: json['success'] as bool,
    elapsedSec: json['elapsedSec'] as int,
    createdAt: DateTime.parse(json['createdAt'] as String),
    failReason: json['failReason'] as String?,
  );
}