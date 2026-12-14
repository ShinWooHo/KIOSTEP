import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/models.dart';

import '../../widgets/big_choice_button.dart';

class PracticeModePanel extends StatelessWidget {
  const PracticeModePanel({super.key, required this.onSelect});

  final ValueChanged<PracticeMode> onSelect;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppTheme.pagePadding),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final mode in PracticeMode.values) ...[
          if (mode != PracticeMode.values.first) const SizedBox(height: 16),
          BigChoiceButton(
            key: ValueKey('mode-card-${mode.name}'),
            label: mode.label,
            subtitle: mode.description,
            onTap: () => onSelect(mode),
          ),
        ],
      ],
    ),
  );
}
