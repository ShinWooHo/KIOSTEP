import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/tap_voice.dart';

import 'notebook_paper.dart';

/// 터치와 음성을 함께 사용할 수 있는 미션을 시작한다.
class MissionStartButton extends StatelessWidget {
  const MissionStartButton({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.primary,
      minimumSize: const Size(0, AppTheme.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    onPressed: sayAnd(context, '시작하기', onStart),
    child: const Row(
      children: [
        Icon(Icons.play_arrow_rounded, size: 36),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '시작하기',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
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
      ],
    ),
  );
}
