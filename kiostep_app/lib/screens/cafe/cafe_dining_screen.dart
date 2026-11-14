import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/cafe_models.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_menu_screen.dart';

/// 카페 연습 1단계: 매장/포장 선택.
class CafeDiningScreen extends StatelessWidget {
  const CafeDiningScreen({super.key});

  static const int totalSteps = 4;

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '카페 주문 연습',
      guide: '드시고 가세요, 가져가세요?',
      step: 1,
      totalSteps: totalSteps,
      showMic: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          for (final d in DiningOption.values) ...[
            BigChoiceButton(
              leading: d.emoji,
              label: d.label,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) =>
                    CafeMenuScreen(order: CafeOrder()..dining = d),
              )),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
