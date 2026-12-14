import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import 'practice_tone.dart';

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
    // 그 색을 옅게 푼 바탕과 얇은 테두리(그림자 없음).
    final tone = PracticePalette.of(context).brand(primary);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    Widget key(String label, VoidCallback onTap, {bool muted = false}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: AppTheme.buttonHeight,
            child: muted
                ? OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFFDFDFD),
                      foregroundColor: primary,
                      side: BorderSide(color: tone.border, width: 1.5),
                      shape: shape,
                    ),
                    onPressed: onTap,
                    // 좁은 창 안에서도 '전체 지움'이 두 줄로 꺾이지 않게 한다.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, maxLines: 1),
                    ),
                  )
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      // 흰 바탕에 매장 색을 옅게.
                      backgroundColor: Color.lerp(Colors.white, primary, .07),
                      foregroundColor: primary,
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      side: BorderSide(color: tone.border, width: 1.5),
                      shape: shape,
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
