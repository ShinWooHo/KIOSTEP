import 'package:material_ui/material_ui.dart';

import '../data/mission_models.dart';

/// 미션에서 해야 할 일. 한 줄씩 나눈 내용([Mission.steps])이 있으면 목록으로,
/// 없으면 지시문 한 문장([Mission.goal])으로 보여 준다.
class MissionSteps extends StatelessWidget {
  const MissionSteps({super.key, required this.mission, required this.color});

  final Mission mission;

  /// 글씨·체크 표시 색.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.bold,
      color: color,
      height: 1.3,
    );
    if (mission.steps.isEmpty) return Text(mission.goal, style: style);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final step in mission.steps)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 3, right: 8),
                  child: Icon(
                    Icons.check_circle_outline,
                    size: 24,
                    color: color,
                  ),
                ),
                Expanded(child: Text(step, style: style)),
              ],
            ),
          ),
      ],
    );
  }
}
