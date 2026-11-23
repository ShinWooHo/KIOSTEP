import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/practice_flow.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/mission_models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_dining_screen.dart';
import 'cafe_widgets.dart';

/// 결제가 끝난 뒤 주문 완료 화면에 넘기는 값.
class CafeDoneResult {
  const CafeDoneResult({
    required this.orderNo,
    required this.payLabel,
    this.grade,
  });

  /// 화면에 크게 보여 줄 주문 번호.
  final String orderNo;

  /// 고른 결제 수단 이름(예: 카드 결제).
  final String payLabel;

  /// 미션 채점 결과. 미션 중이 아니면 null.
  final MissionGrade? grade;
}

/// 카페 연습 마지막: 주문 완료(번호표 + 주문 내역).
class CafeDoneScreen extends StatelessWidget {
  const CafeDoneScreen({super.key, required this.order, required this.result});

  final CafeOrder order;
  final CafeDoneResult result;

  @override
  Widget build(BuildContext context) {
    final grade = result.grade;
    final color = order.layout.color;
    return CafeKioskTheme(
      layout: order.layout,
      // 결제가 끝났으므로 뒤로 가도 결제 화면이 아니라 연습 밖으로 나간다.
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) exitPracticeFlow(Navigator.of(context));
        },
        child: KioskScaffold(
          title: '주문 완료',
          guide: '주문이 끝났어요. 번호가 불리면 받아 가세요.',
          step: CafeDiningScreen.totalSteps + 1,
          totalSteps: CafeDiningScreen.totalSteps,
          brand: order.layout.storeName,
          stepLabels: cafeStepLabels,
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 미션 중에는 주문이 됐다는 말보다 미션 성공/실패가 먼저 보여야 한다.
              if (grade != null) ...[
                _MissionResultBox(grade: grade),
                const SizedBox(height: 16),
              ],
              KioskPanel(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: Column(
                  children: [
                    Icon(Icons.check_circle, size: 56, color: color),
                    const SizedBox(height: 6),
                    const Text(
                      '주문 완료!',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('주문 번호', style: TextStyle(fontSize: 22)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        result.orderNo,
                        style: TextStyle(
                          fontSize: 72,
                          fontWeight: FontWeight.bold,
                          color: color,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const Text(
                      '번호가 불리면 받아 가세요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20),
                    ),
                    const Divider(height: 32),
                    _row('주문 방법', order.dining?.label ?? ''),
                    for (final c in order.cart)
                      _row(
                        '${c.item.name} ${c.quantity}개',
                        won(c.total),
                        note: c.optionText.isEmpty ? null : c.optionText,
                      ),
                    const Divider(height: 24),
                    _row('결제 수단', result.payLabel),
                    _row('결제 금액', won(order.totalPrice), strong: true),
                  ],
                ),
              ),
            ],
          ),
          bottom: ElevatedButton(
            onPressed: () {
              sayTap(context, '확인');
              exitPracticeFlow(Navigator.of(context));
            },
            child: const Text('확인'),
          ),
        ),
      ),
    );
  }

  /// 영수증 한 줄: 왼쪽 이름(아래 작은 설명), 오른쪽 값.
  Widget _row(String label, String value, {String? note, bool strong = false}) {
    final weight = strong ? FontWeight.bold : FontWeight.normal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: strong ? 22 : 20,
                    fontWeight: weight,
                  ),
                ),
                if (note != null)
                  Text(
                    note,
                    style: const TextStyle(fontSize: 17, color: Colors.black54),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: strong ? 24 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// 주문 완료 화면 위에 붙는 미션 채점 결과.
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.08), Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ok ? '🎉 미션 성공!' : '😢 미션 실패',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ok ? '미션대로 주문했어요.' : '미션과 다르게 주문했어요.',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '걸린 시간: ${min > 0 ? '$min분 ' : ''}$sec초',
            style: const TextStyle(fontSize: 20),
          ),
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
