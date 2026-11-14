import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/responsive.dart';
import '../../data/cafe_models.dart';
import '../../data/mock/mock_cafe_data.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_cart_screen.dart';
import 'cafe_dining_screen.dart';
import 'cafe_option_sheet.dart';

/// 카페 연습 2단계: 메뉴 고르기 (분류 탭 + 메뉴 격자 + 아래 장바구니 바).
class CafeMenuScreen extends StatefulWidget {
  const CafeMenuScreen({super.key, required this.order});

  final CafeOrder order;

  @override
  State<CafeMenuScreen> createState() => _CafeMenuScreenState();
}

class _CafeMenuScreenState extends State<CafeMenuScreen> {
  String _categoryId = MockCafeData.categories.first.id;

  Future<void> _pick(MenuItem item) async {
    final added = await showCafeOptionSheet(context, item);
    if (added != null) setState(() => widget.order.cart.add(added));
  }

  @override
  Widget build(BuildContext context) {
    final items =
        MockCafeData.items.where((m) => m.categoryId == _categoryId).toList();
    final order = widget.order;
    return KioskScaffold(
      title: '메뉴 고르기',
      guide: '드실 메뉴를 눌러 주세요.',
      step: 2,
      totalSteps: CafeDiningScreen.totalSteps,
      showMic: true,
      body: Column(
        children: [
          // 분류 탭
          SizedBox(
            height: 72,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.pagePadding, vertical: 10),
              children: [
                for (final c in MockCafeData.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ChoiceChip(
                      label: Text(c.name, style: const TextStyle(fontSize: 22)),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      selected: c.id == _categoryId,
                      onSelected: (_) => setState(() => _categoryId = c.id),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(AppTheme.pagePadding),
              crossAxisCount: context.gridColumns(),
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.82,
              children: [
                for (final m in items)
                  _MenuCard(item: m, onTap: m.soldOut ? null : () => _pick(m)),
              ],
            ),
          ),
        ],
      ),
      bottom: _CartBar(
        count: order.totalCount,
        total: order.totalPrice,
        onTap: order.cart.isEmpty
            ? null
            : () async {
                await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => CafeCartScreen(order: order),
                ));
                setState(() {}); // 장바구니에서 바뀐 내용 반영
              },
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.item, required this.onTap});

  final MenuItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: item.soldOut ? Colors.grey.shade200 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: item.soldOut ? Colors.grey : AppTheme.primary, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(item.emoji, style: const TextStyle(fontSize: 56)),
                  const SizedBox(height: 8),
                  Text(item.name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(item.soldOut ? '품절' : won(item.price),
                      style: theme.textTheme.bodyLarge?.copyWith(
                          color: item.soldOut ? Colors.red : null)),
                ],
              ),
              ),
              ),
            ),
            if (item.isPopular && !item.soldOut)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('인기',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({required this.count, required this.total, this.onTap});

  final int count;
  final int total;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.shopping_cart, size: 30),
      label: Text(count == 0 ? '메뉴를 골라 주세요' : '$count개 · ${won(total)} 주문하기'),
    );
  }
}
