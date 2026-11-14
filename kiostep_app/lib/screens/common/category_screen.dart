import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/models.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'mode_select_screen.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '업종 선택',
      guide: '어떤 키오스크를 연습할까요?',
      showMic: true,
      showAd: true,
      body: ListView.separated(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        itemCount: BusinessType.values.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, i) {
          final type = BusinessType.values[i];
          return BigChoiceButton(
            leading: type.emoji,
            label: type.label,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ModeSelectScreen(type: type)),
            ),
          );
        },
      ),
    );
  }
}
