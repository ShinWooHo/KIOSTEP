import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/practice_flow.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/cafe_repository.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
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
    // 미션 중이면 결제를 누른 순간까지를 걸린 시간으로 본다.
    final mission = currentMission.value;
    final elapsedSec = missionElapsedSec;

    final orderId = await CafeRepository().submitOrder(order);

    // F-MS01 미션 중이면 주문 내용을 채점하고 결과를 서버에 남긴다.
    final grade =
        mission == null ? null : gradeCafeMission(mission, order, elapsedSec);
    if (mission != null && grade != null) {
      await MissionRepository()
          .saveResult(mission: mission, grade: grade, cafeOrderId: orderId);
    }
    if (!context.mounted) return;
    final orderNo = orderId?.toString() ?? '127';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        // 미션 중에는 주문이 됐다는 말보다 미션 성공/실패가 먼저 보여야 한다.
        title: Text(
          grade == null
              ? '주문 완료!'
              : grade.success
                  ? '🎉 미션 성공!'
                  : '😢 미션 실패',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: grade == null
                ? null
                : grade.success
                    ? _MissionResultBox.green
                    : _MissionResultBox.red,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (grade != null) ...[
                _MissionResultBox(grade: grade),
                const SizedBox(height: 16),
              ],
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
        ),
        actions: [
          TextButton(
            onPressed: () {
              final navigator = Navigator.of(dialogContext)..pop();
              exitPracticeFlow(navigator);
            },
            child: const Text('확인', style: TextStyle(fontSize: 20)),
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

/// 주문 완료 창 아래에 붙는 미션 채점 결과.
class _MissionResultBox extends StatelessWidget {
  const _MissionResultBox({required this.grade});

  final MissionGrade grade;

  static const green = Color(0xFF1E6B45);
  static const red = Color(0xFF9C2B2B);

  @override
  Widget build(BuildContext context) {
    final ok = grade.success;
    final color = ok ? green : red;
    final min = grade.elapsedSec ~/ 60;
    final sec = grade.elapsedSec % 60;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ok ? '미션대로 주문했어요.' : '미션과 다르게 주문했어요.',
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 6),
          Text('걸린 시간: ${min > 0 ? '$min분 ' : ''}$sec초',
              style: const TextStyle(fontSize: 20)),
          for (final reason in grade.reasons)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('• $reason', style: const TextStyle(fontSize: 20)),
            ),
        ],
      ),
    );
  }
}
