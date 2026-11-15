import 'package:material_ui/material_ui.dart';

/// 업종별 연습 화면 묶음(카페 주문, 기차 예매, 병원 접수)의 첫 화면에 붙이는 이름.
const String _practiceFlowRoute = 'practice-flow';

/// 연습 첫 화면으로 들어가는 길. 이 이름을 보고 [exitPracticeFlow]가 돌아갈 곳을 찾는다.
MaterialPageRoute<void> practiceFlowRoute(WidgetBuilder builder) =>
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: _practiceFlowRoute),
      builder: builder,
    );

/// 연습을 끝내고, 연습을 시작했던 화면(연습/미션 고르기 또는 미션 목록)으로 돌아간다.
/// 앱 맨 첫 화면까지 가지 않는다.
void exitPracticeFlow(NavigatorState navigator) {
  navigator.popUntil((r) => r.settings.name == _practiceFlowRoute || r.isFirst);
  // 지금 맨 위는 연습 첫 화면이다. 그것까지 닫아 시작했던 화면을 보여 준다.
  if (navigator.canPop()) navigator.pop();
}
