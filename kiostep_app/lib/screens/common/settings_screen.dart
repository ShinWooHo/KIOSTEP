import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../core/app_theme.dart';
import '../../widgets/big_choice_button.dart';

/// 글씨 크기, 음성 안내 켜기/끄기.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          Text('글씨 크기', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 12),
          for (final (label, scale) in AppSettings.textScaleOptions) ...[
            BigChoiceButton(
              label: label,
              selected: settings.textScale == scale,
              onTap: () => settings.setTextScale(scale),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 24),
          SwitchListTile(
            title: Text('음성 안내', style: theme.textTheme.titleLarge),
            subtitle: const Text('화면이 바뀔 때 안내를 읽어 줍니다'),
            value: settings.voiceGuideEnabled,
            onChanged: settings.setVoiceGuideEnabled,
          ),
        ],
      ),
    );
  }
}
