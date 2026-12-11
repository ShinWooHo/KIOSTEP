import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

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
    final theme = Theme.of(context);
    // 화면에 입혀진 색(카페 매장 색 등)을 따른다. 기본값은 AppTheme.primary와 같다.
    final primary = theme.colorScheme.primary;
    final fg = selected ? Colors.white : primary;
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Material(
        color: selected ? primary : AppTheme.background,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppTheme.buttonHeight),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: primary, width: 2),
            ),
            child: Row(
              children: [
                if (leading != null) ...[
                  Text(leading!, style: const TextStyle(fontSize: 36)),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.titleLarge?.copyWith(color: fg),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: selected ? fg : AppTheme.body,
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_circle, color: fg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
