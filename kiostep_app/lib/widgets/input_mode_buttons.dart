import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/tap_voice.dart';
import 'notebook_theme.dart';
import 'notebook_paper.dart';
import '../data/mission_models.dart';

/// 미션을 "말로 하기 / 버튼으로 하기" 중 어떻게 할지 고르는 큰 버튼 두 개.
/// 누르면 고른 것을 읽어 주고 바로 [onPick]을 부른다.
class InputModeButtons extends StatelessWidget {
  const InputModeButtons({
    super.key,
    required this.onPick,
    this.touchOnly = false,
    this.heading,
    this.optionBuilder,
  });

  final ValueChanged<InputMode> onPick;
  final bool touchOnly;

  /// 상세 안내창에서만 제목과 좁은 화면의 버튼 내용을 바꾼다.
  final Widget? heading;
  final Widget Function(InputMode mode)? optionBuilder;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading ?? Text('어떻게 해 볼까요?', style: Theme.of(context).textTheme.titleLarge),
        for (final mode in touchOnly ? const [InputMode.touch] : InputMode.values) ...[
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              backgroundColor: AppTheme.missionSurface,
              foregroundColor: AppTheme.missionInk,
              side: const BorderSide(color: AppTheme.missionBrown, width: 1.5),
            ),
            onPressed: sayAnd(context, mode.label, () => onPick(mode)),
            child: optionBuilder?.call(mode) ?? Row(
              children: [
                Icon(mode.icon, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mode.label,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        mode.hint,
                        style: const TextStyle(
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
          ),
        ],
      ],
    );
  }
}

/// 방식을 고르는 창을 띄운다. 고르지 않고 닫으면 null.
Future<InputMode?> askInputMode(BuildContext context, {bool touchOnly = false}) {
  return showNotebookDialog<InputMode>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      content: InputModeButtons(
          touchOnly: touchOnly,
        onPick: (mode) => Navigator.of(dialogContext).pop(mode),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('닫기', style: TextStyle(fontSize: 20)),
        ),
      ],
    ),
  );
}
