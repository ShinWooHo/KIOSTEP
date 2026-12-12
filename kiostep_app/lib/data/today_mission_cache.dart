import 'mission_models.dart';

/// 앱을 켜 둔 동안 오늘의 미션을 기억해 둔다.
///
/// 새 화면과 직관적인 화면의 홈이 같은 것을 쓴다. 그래서 설정에서 화면 모양을 바꿔도
/// 오늘의 미션이 새로 뽑히지 않는다.
class TodayMissionCache {
  TodayMissionCache._();

  /// 기억해 둔 오늘의 미션.
  static Mission? mission;

  /// [mission]을 만든 날짜와 회원(예: "2026-12-12/22"). 날이나 회원이 바뀌면 다시 만든다.
  static String? key;
}
