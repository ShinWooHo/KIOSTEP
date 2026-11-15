import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/cafe_repository.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_dining_screen.dart';

/// 카페 연습 4단계: 결제 수단 선택 → 주문 완료(번호표). 실제 결제는 없음.
class CafePaymentScreen extends StatelessWidget {
  const CafePaymentScreen({super.key, required this.order});

  final CafeOrder order;

  static const _methods = [
    ('💳', '카드 결제', '카드를 아래 투입구에 꽂아 주세요'),
    ('📱', '휴대폰 결제', '삼성페이·카카오페이 등'),
    ('🎟️', '쿠폰 사용', '기프티콘 바코드를 찍어 주세요'),
  ];

  Future<void> _pay(BuildContext context, String howTo) async {
    // F-C03 서버에 모의 주문을 보내 주문번호를 받는다. 실패하면 로컬 번호로 진행.
    final orderId = await CafeRepository().submitOrder(order);
    if (!context.mounted) return;
    final orderNo = orderId?.toString() ?? '127';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('주문 완료!', style: TextStyle(fontSize: 28)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('($howTo)', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            const Text('주문 번호', style: TextStyle(fontSize: 22)),
            Text(orderNo,
                style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.bold,
                    color: order.layout.color)),
            const Text('번호가 불리면 음료를 받아 가세요.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 20)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext)
              ..pop()
              ..popUntil((r) => r.isFirst),
            child: const Text('처음으로', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CafeKioskTheme(
      layout: order.layout,
      child: KioskScaffold(
        title: '결제',
        guide: '${won(order.totalPrice)}을 어떻게 내시겠어요?',
        step: 4,
        totalSteps: CafeDiningScreen.totalSteps,
        body: ListView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          children: [
            for (final (emoji, label, howTo) in _methods) ...[
              BigChoiceButton(
                leading: emoji,
                label: label,
                subtitle: howTo,
                onTap: () => _pay(context, howTo),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}
