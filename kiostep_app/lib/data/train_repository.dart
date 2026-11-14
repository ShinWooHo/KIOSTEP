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

TrainRepository trainRepository = MockTrainRepository();
