import 'package:dio/dio.dart';

import 'auth_repository.dart';
import 'cafe_repository.dart';
import 'mission_models.dart';

/// 미션 백엔드(Spring Boot) 연동.
/// F-MS01 미션 결과 저장.
class MissionRepository {
  MissionRepository({Dio? dio}) : _dio = dio ?? _defaultDio();

  final Dio _dio;

  static Dio _defaultDio() => Dio(BaseOptions(
        baseUrl: CafeRepository.baseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      ));

  /// F-MS01 채점 결과를 서버에 남긴다. 저장됐으면 true.
  /// 서버에 못 붙어도 화면은 그대로 진행한다(결과는 화면에만 보인다).
  Future<bool> saveResult({
    required Mission mission,
    required MissionGrade grade,
    int? cafeOrderId,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>('/api/missions/results', data: {
        'memberId': AuthRepository.current?.memberId,
        'missionId': mission.id,
        'businessType': mission.type.name,
        'success': grade.success,
        'elapsedSec': grade.elapsedSec,
        'failReason': grade.success ? null : grade.reasons.join(' '),
        'cafeOrderId': cafeOrderId,
      });
      return true;
    } catch (_) {
      return false;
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
