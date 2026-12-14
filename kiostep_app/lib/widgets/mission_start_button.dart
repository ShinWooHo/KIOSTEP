import 'package:material_ui/material_ui.dart';

import '../core/tap_voice.dart';
import 'notebook_paper.dart';
import 'practice_tone.dart';

/// 미션을 시작하는 큰 버튼 하나.
/// 말로 할지 버튼으로 할지 미리 고르지 않는다. 미션 중에 마이크도, 화면 버튼도 다 쓸 수 있고,
/// 기록에는 실제로 마이크를 썼는지로 남는다(inputModeOf).
/// 누르면 "시작하기"를 읽어 주고 바로 [onStart]를 부른다.
class MissionStartButton extends StatelessWidget {
  const MissionStartButton({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final tone = ToneColors.mission;
    // 검정 테두리와 딱 떨어지는 그림자(앱 전체의 카드 모양과 같다).
    final button = OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        backgroundColor: tone.fill,
        foregroundColor: ToneColors.ink,
        side: const BorderSide(color: ToneColors.ink, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ToneColors.radius),
        ),
      ),
      onPressed: sayAnd(context, '시작하기', onStart),
      child: Row(
        children: [
          ToneDot(icon: Icons.play_arrow_rounded, color: tone.accent, size: 48),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '시작하기',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: ToneColors.ink,
                  ),
                ),
                Text(
                  '화면을 눌러도 되고, 마이크를 누르고 말해도 돼요',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.normal,
                    color: NotebookPaper.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_rounded, size: 24, color: tone.accent),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ToneColors.radius),
        boxShadow: ToneColors.hardShadow,
      ),
      child: button,
    );
  }
}
