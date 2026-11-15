import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_menu_screen.dart';

/// 카페 연습 1단계: 매장/포장 선택.
/// 연습을 시작할 때마다 키오스크 화면 구성(색·배치)을 새로 뽑는다.
class CafeDiningScreen extends StatefulWidget {
  const CafeDiningScreen({super.key});

  static const int totalSteps = 4;

  @override
  State<CafeDiningScreen> createState() => _CafeDiningScreenState();
}

class _CafeDiningScreenState extends State<CafeDiningScreen> {
  /// 이 화면에 들어올 때 한 번 뽑아, 주문이 끝날 때까지 같은 구성을 쓴다.
  final CafeKioskLayout _layout = CafeKioskLayout.next();

  @override
  Widget build(BuildContext context) {
    return CafeKioskTheme(
      layout: _layout,
      child: KioskScaffold(
        title: '카페 주문 연습',
        guide: '드시고 가세요, 가져가세요?',
        step: 1,
        totalSteps: CafeDiningScreen.totalSteps,
        showMic: true,
        body: ListView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          children: [
            for (final d in _layout.diningOptions) ...[
              BigChoiceButton(
                leading: d.emoji,
                label: d.label,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => CafeMenuScreen(
                      order: CafeOrder(layout: _layout)..dining = d),
                )),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}
