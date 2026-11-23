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
    // 화면에 입혀진 색(카페 매장 색 등)을 따른다. 기본값은 AppTheme.primary와 같다.
    final primary = Theme.of(context).colorScheme.primary;
    Widget key(String label, VoidCallback onTap, {bool muted = false}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: AppTheme.buttonHeight,
            child: muted
                ? OutlinedButton(
                    onPressed: onTap,
                    // 좁은 창 안에서도 '전체 지움'이 두 줄로 꺾이지 않게 한다.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, maxLines: 1),
                    ),
                  )
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: primary,
                      side: BorderSide(color: primary, width: 2),
                      textStyle: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: onTap,
                    child: Text(label),
                  ),
          ),
        ),
      );
    }

    Widget row(List<String> digits) =>
        Row(children: [for (final d in digits) key(d, () => onDigit(d))]);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row(['1', '2', '3']),
        row(['4', '5', '6']),
        row(['7', '8', '9']),
        Row(
          children: [
            key('전체 지움', onClear, muted: true),
            key('0', () => onDigit('0')),
            key('← 지움', onBackspace, muted: true),
          ],
        ),
      ],
    );
  }
}
