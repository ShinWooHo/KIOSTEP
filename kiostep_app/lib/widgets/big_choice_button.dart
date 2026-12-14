import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/widgets/big_choice_button.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../core/app_theme.dart';
import 'practice_tone.dart';

/// 큰 선택 버튼(업종, 모드, 역 등). 선택되면 색이 바뀝니다.
class BigChoiceButton extends StatelessWidget {
  const BigChoiceButton({
    super.key,
    required this.label,
    required this.onTap,
    this.leading,
    this.subtitle,
    this.selected = false,
  });

  final String label;
  final String? subtitle;
  final String? leading; // 이모지 등
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.BigChoiceButton(label: label, onTap: onTap, leading: leading, subtitle: subtitle, selected: selected);
    final theme = Theme.of(context);
    // 화면에 입혀진 색(카페 매장 색 등)을 따른다. 기본값은 AppTheme.primary와 같다.
    final primary = theme.colorScheme.primary;
    // 옅은 바탕·얇은 테두리 카드. 고르면 매장 색 테두리와 체크 동그라미.
    final tone = ToneColors.brand(primary);
    return Material(
      // 흰 바탕에 매장 색을 옅게(크림색과 섞으면 파랑이 잿빛이 된다).
      color: Color.lerp(Colors.white, primary, selected ? .16 : .06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? primary : tone.border,
          width: selected ? 2.5 : 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppTheme.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              if (leading != null) ...[
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDFDFD),
                    shape: BoxShape.circle,
                    border: Border.all(color: tone.border),
                  ),
                  child: Text(leading!, style: const TextStyle(fontSize: 30)),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: selected ? primary : ToneColors.ink,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: ToneColors.mutedInk,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // 고르기 전에는 빈 동그라미(자리는 같게 둔다).
              if (selected)
                ToneDot(icon: Icons.check_rounded, color: primary, size: 32)
              else
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFDFDFD),
                    border: Border.all(color: tone.border, width: 2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
