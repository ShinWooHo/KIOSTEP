import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_dining_screen.dart';
import 'cafe_menu_art.dart';
import 'cafe_payment_screen.dart';
import 'cafe_points_dialog.dart';
import 'cafe_widgets.dart';

/// 카페 연습 3단계: 주문 내역 확인 (수량 조절, 삭제).
class CafeCartScreen extends StatefulWidget {
  const CafeCartScreen({super.key, required this.order});

  final CafeOrder order;

  @override
  State<CafeCartScreen> createState() => _CafeCartScreenState();
}

class _CafeCartScreenState extends State<CafeCartScreen> {
  /// 결제 전에 실제 매장처럼 포인트 적립을 한 번 물어본다.
  Future<void> _toPayment() async {
    final order = widget.order;
    sayTap(context, '결제하기');
    final proceed = await showCafePointsDialog(
      context,
      theme: order.layout.themed(Theme.of(context)),
    );
    if (!proceed || !mounted) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CafePaymentScreen(order: order)));
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    return CafeKioskTheme(
      layout: order.layout,
      child: KioskScaffold(
        title: '주문 확인',
        guide: '주문하신 내용이 맞는지 확인해 주세요.',
        step: 3,
        totalSteps: CafeDiningScreen.totalSteps,
        brand: order.layout.storeName,
        stepLabels: cafeStepLabels,
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: order.layout.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  '${order.dining?.emoji ?? ''} ${order.dining?.label ?? ''}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: order.layout.color,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (order.cart.isEmpty)
              const KioskPanel(
                padding: EdgeInsets.all(32),
                child: Text(
                  '담긴 메뉴가 없어요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              )
            else
              KioskPanel(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    for (final c in order.cart) ...[
                      if (c != order.cart.first) const Divider(height: 1),
                      _CartLine(
                        item: c,
                        onMinus: c.quantity > 1
                            ? () => setState(() => c.quantity--)
                            : null,
                        onPlus: c.quantity < 9
                            ? () => setState(() => c.quantity++)
                            : null,
                        onRemove: () {
                          sayTap(context, '${c.item.name} 빼기');
                          setState(() => order.cart.remove(c));
                        },
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 16),
            KioskPanel(
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('총 수량', style: TextStyle(fontSize: 20)),
                      ),
                      Text(
                        '${order.totalCount}개',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '결제 금액',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        won(order.totalPrice),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: order.layout.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        bottom: Row(
          children: [
            Expanded(
              flex: 4,
              child: OutlinedButton(
                onPressed: () {
                  sayTap(context, '추가 주문');
                  Navigator.of(context).pop();
                },
                child: const Text('추가 주문'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 5,
              child: ElevatedButton(
                onPressed: order.cart.isEmpty ? null : _toPayment,
                child: const Text('결제하기'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 주문 내역 한 줄: 메뉴·옵션, 수량 조절, 줄 금액, 삭제.
class _CartLine extends StatelessWidget {
  const _CartLine({
    required this.item,
    required this.onMinus,
    required this.onPlus,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MenuPhoto(item: item.item, size: 60),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.item.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                            ),
                          ),
                          if (item.optionText.isNotEmpty)
                            Text(
                              item.optionText,
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.black54,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '이 메뉴 빼기',
                      iconSize: 28,
                      icon: const Icon(Icons.close),
                      onPressed: onRemove,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    QtyStepper(
                      quantity: item.quantity,
                      buttonSize: 44,
                      onMinus: onMinus,
                      onPlus: onPlus,
                    ),
                    Expanded(
                      child: Text(
                        won(item.total),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
