import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../data/mission_models.dart';

/// 미션 채점 결과 상자. 주문 완료·승차권 화면 맨 위에 붙는다.
/// 성공이면 초록, 실패면 빨강으로 걸린 시간과 틀린 점을 보여 준다.
class MissionResultBox extends StatelessWidget {
  const MissionResultBox({
    super.key,
    required this.grade,
    required this.okText,
    required this.failText,
  });

  final MissionGrade grade;

  /// 성공했을 때 한 줄(예: 미션대로 주문했어요.).
  final String okText;

  /// 실패했을 때 한 줄(예: 미션과 다르게 주문했어요.).
  final String failText;

  static const green = AppTheme.practiceGreen;
  static const red = AppTheme.error;

  @override
  Widget build(BuildContext context) {
    final ok = grade.success;
    final color = ok ? green : red;
    final min = grade.elapsedSec ~/ 60;
    final sec = grade.elapsedSec % 60;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ok ? AppTheme.practiceSurface : AppTheme.missionSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ok ? '🎉 미션 성공!' : '😢 미션 실패',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ok ? okText : failText,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '걸린 시간: ${min > 0 ? '$min분 ' : ''}$sec초',
            style: const TextStyle(fontSize: 20),
          ),
          for (final reason in grade.reasons)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('• $reason', style: const TextStyle(fontSize: 20)),
            ),
        ],
      ),
    );
  }
}