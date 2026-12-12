import 'package:material_ui/material_ui.dart';

import '../data/mission_models.dart';
import 'practice_tone.dart';

/// 미션 채점 결과 상자. 주문 완료·승차권 화면 맨 위에 붙는다.
/// 성공이면 세이지, 실패면 벽돌색 카드로 걸린 시간과 틀린 점을 보여 준다.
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

  static final green = ToneColors.practice.accent;
  static final red = ToneColors.retry.accent;

  @override
  Widget build(BuildContext context) {
    final ok = grade.success;
    final palette = PracticePalette.of(context);
    final tone = ok ? palette.practice : palette.retry;
    final min = grade.elapsedSec ~/ 60;
    final sec = grade.elapsedSec % 60;
    const body = TextStyle(fontSize: 20, height: 1.4, color: ToneColors.ink);
    return SizedBox(
      width: double.infinity,
      child: ToneCard(
        tone: tone,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ToneDot(
                  icon: ok ? Icons.check_rounded : Icons.replay_rounded,
                  color: tone.accent,
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    ok ? '미션 성공!' : '미션 실패',
                    style: TextStyle(
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: tone.accent,
                    ),
                  ),
                ),
                const ToneSticker.mission(size: 48),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              ok ? okText : failText,
              style: const TextStyle(
                fontSize: 22,
                height: 1.35,
                fontWeight: FontWeight.w700,
                color: ToneColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            TonePill(
              '걸린 시간: ${min > 0 ? '$min분 ' : ''}$sec초',
              tone: tone,
              icon: Icons.schedule_rounded,
            ),
            for (final reason in grade.reasons)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 22,
                        color: tone.accent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(reason, style: body)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
