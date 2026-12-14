import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/core/app_theme.dart';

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
  final String? leading;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final foreground = selected ? theme.colorScheme.onPrimary : primary;
    return Semantics(
      button: true,
      selected: selected ? true : null,
      enabled: onTap != null,
      child: Material(
        color: selected ? primary : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: primary, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppTheme.buttonHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  if (leading != null) ...[
                    ExcludeSemantics(
                      child: Text(
                        leading!,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 36),
                      ),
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
                            color: foreground,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: foreground,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.check, color: foreground),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
