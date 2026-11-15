import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_dining_screen.dart';
import 'cafe_payment_screen.dart';

/// 카페 연습 3단계: 주문 내역 확인 (수량 조절, 삭제).
class CafeCartScreen extends StatefulWidget {
  const CafeCartScreen({super.key, required this.order});

  final CafeOrder order;

  @override
  State<CafeCartScreen> createState() => _CafeCartScreenState();
}

class _CafeCartScreenState extends State<CafeCartScreen> {
  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final theme = Theme.of(context);
    return CafeKioskTheme(
      layout: order.layout,
      child: KioskScaffold(
        title: '주문 확인',
        guide: '주문하신 내용이 맞는지 확인해 주세요.',
        step: 3,
        totalSteps: CafeDiningScreen.totalSteps,
        body: ListView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          children: [
            Text(
              '${order.dining?.emoji ?? ''} ${order.dining?.label ?? ''}',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (final c in order.cart)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Text(c.item.emoji, style: const TextStyle(fontSize: 40)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.item.name,
                              style: theme.textTheme.titleLarge,
                            ),
                            Text(
                              c.optionText,
                              style: theme.textTheme.bodyMedium,
                            ),
                            Text(
                              won(c.total),
                              style: theme.textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        iconSize: 30,
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => setState(() {
                          if (c.quantity > 1) {
                            c.quantity--;
                          } else {
                            order.cart.remove(c);
                          }
                        }),
                      ),
                      Text('${c.quantity}', style: theme.textTheme.titleLarge),
                      IconButton(
                        iconSize: 30,
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: c.quantity < 9
                            ? () => setState(() => c.quantity++)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            if (order.cart.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  '담긴 메뉴가 없어요.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            const Divider(height: 32),
            Row(
              children: [
                Text('합계', style: theme.textTheme.headlineMedium),
                const Spacer(),
                Text(
                  won(order.totalPrice),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: order.layout.color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('메뉴 더 고르기'),
            ),
          ],
        ),
        bottom: ElevatedButton(
          onPressed: order.cart.isEmpty
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CafePaymentScreen(order: order),
                  ),
                ),
          child: const Text('결제하기'),
        ),
      ),
    );
  }
}
