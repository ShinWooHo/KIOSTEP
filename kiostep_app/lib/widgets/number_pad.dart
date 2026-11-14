import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// 키오스크식 큰 숫자 키패드 (1~9, 지우기, 0, 전체 지우기).
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    Widget key(String label, VoidCallback onTap, {bool muted = false}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: AppTheme.buttonHeight,
            child: muted
                ? OutlinedButton(onPressed: onTap, child: Text(label))
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primary,
                      side: const BorderSide(color: AppTheme.primary, width: 2),
                      textStyle: const TextStyle(
                          fontSize: 30, fontWeight: FontWeight.bold),
                    ),
                    onPressed: onTap,
                    child: Text(label),
                  ),
          ),
        ),
      );
    }

    Widget row(List<String> digits) => Row(children: [
          for (final d in digits) key(d, () => onDigit(d)),
        ]);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row(['1', '2', '3']),
        row(['4', '5', '6']),
        row(['7', '8', '9']),
        Row(children: [
          key('전체 지움', onClear, muted: true),
          key('0', () => onDigit('0')),
          key('← 지움', onBackspace, muted: true),
        ]),
      ],
    );
  }
}
