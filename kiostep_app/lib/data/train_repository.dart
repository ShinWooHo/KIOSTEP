import 'package:dio/dio.dart';

import 'cafe_repository.dart';
import 'mock/mock_train_data.dart';
import 'models.dart';

/// 화면은 이 인터페이스만 사용합니다.
/// 서버가 생기면 ApiTrainRepository(implements TrainRepository)를 만들고
/// 아래 [trainRepository]만 교체하면 됩니다.
abstract class TrainRepository {
  Future<List<Station>> fetchStations();
  Future<List<Train>> fetchTrains({
    required Station from,
    required Station to,
    required DateTime date,
  });
}

class MockTrainRepository implements TrainRepository {
  @override
  Future<List<Station>> fetchStations() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return MockTrainData.stations;
  }

  @override
  Future<List<Train>> fetchTrains({
    required Station from,
    required Station to,
    required DateTime date,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return MockTrainData.trains;
  }
}

/// 기차 백엔드(Spring Boot) 연동.
/// 서버에 못 붙으면 목업으로 떨어져 데모가 끊기지 않게 한다.
class ApiTrainRepository implements TrainRepository {
  ApiTrainRepository({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: CafeRepository.baseUrl,
              connectTimeout: const Duration(seconds: 3),
              receiveTimeout: const Duration(seconds: 3),
            ));

  final Dio _dio;

  @override
  Future<List<Station>> fetchStations() async {
    try {
      final res = await _dio.get<List<dynamic>>('/api/train/stations');
      return res.data!
          .map((e) => Station.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return MockTrainData.stations;
    }
  }

  @override
  Future<List<Train>> fetchTrains({
    required Station from,
    required Station to,
    required DateTime date,
  }) async {
    try {
      final res = await _dio.get<List<dynamic>>(
        '/api/train/schedules',
        queryParameters: {
          'dep': from.id,
          'arr': to.id,
          'date': _ymd(date),
        },
      );
      return res.data!
          .map((e) => Train.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return MockTrainData.trains;
    }
  }

  /// 2026-11-16 형식 (서버 LocalDate)
  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

TrainRepository trainRepository = ApiTrainRepository();
