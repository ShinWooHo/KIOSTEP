import 'dart:async';

import 'package:kiostep_app/data/mock/mock_missions.dart';

/// 모든 시험 파일에 먼저 적용된다.
/// 정해 둔 기차 미션은 목록을 열 때마다 출발역이 바뀌므로, 시험에서는 서울로 고정해
/// 늘 같은 미션이 나오게 한다. 바뀌는 것 자체는 train_mission_departure_test.dart가 본다.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  MockMissions.pinnedTrainDeparture = '서울';
  await testMain();
}
