import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../core/format.dart';
import '../../core/voice_match.dart';
import '../../core/voice_service.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/mission_tracker.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/practice_tone.dart';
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
  /// [byVoice]면 말로 넘어온 것이다. 포인트 적립 창은 눌러서만 쓸 수 있어 건너뛴다.
  Future<void> _toPayment({bool byVoice = false}) async {
    final order = widget.order;
    if (byVoice) {
      if (AppSettingsScope.of(context).voiceGuideEnabled) {
        voice.speakTap('결제하기를 선택했어요. 포인트 적립은 건너뛸게요.');
      }
    } else {
      sayTap(context, '결제하기');
      final proceed = await showCafePointsDialog(
        context,
        theme: order.layout.themed(Theme.of(context)),
      );
      if (!proceed || !mounted) return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CafePaymentScreen(order: order)));
  }

  /// 말로 하기. "결제할게요", "맞아요" → 결제로, "더 담을게요" → 메뉴로 돌아가기.
  Future<bool> _onVoice(String heard) async {
    if (VoiceMatch.hasAny(heard, ['추가', '더담', '더고', '더주문', '메뉴'])) {
      sayTap(context, '추가 주문');
      Navigator.of(context).pop();
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['결제', '계산', '맞아', '맞습', '확인', '주문'])) {
      if (widget.order.cart.isEmpty) return false;
      await _toPayment(byVoice: true);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    return CafeKioskTheme(
      layout: order.layout,
      child: Builder(builder: (context) => _build(context, order)),
    );
  }

  Widget _build(BuildContext context, CafeOrder order) {
    final tone = cafeTone(context);
    final divider = Divider(height: 1, color: tone.border);
    return KioskScaffold(
      title: '주문 확인',
      guide: '주문하신 내용이 맞는지 확인해 주세요.',
      step: 3,
      totalSteps: CafeDiningScreen.totalSteps,
      brand: order.layout.storeName,
      brandLogo: BrandLogo(brand: order.layout.brand, size: 34),
      stepLabels: cafeStepLabels,
      showMic: true,
      onVoice: _onVoice,
      body: ColoredBox(
        color: cafePaper(context),
        child: ListView(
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
                  color: tone.fill,
                  border: Border.all(color: tone.border),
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
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: ToneColors.ink,
                  ),
                ),
              )
            else
              KioskPanel(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    for (final c in order.cart) ...[
                      if (c != order.cart.first) divider,
                      _CartLine(
                        item: c,
                        onMinus: c.quantity > 1
                            ? () {
                                // 담은 수량을 줄이면 실수로 센다.
                                missionTracker.mistake('메뉴');
                                setState(() => c.quantity--);
                              }
                            : null,
                        onPlus: c.quantity < 9
                            ? () => setState(() => c.quantity++)
                            : null,
                        onRemove: () {
                          sayTap(context, '${c.item.name} 빼기');
                          // 담은 메뉴를 빼면 메뉴를 잘못 고른 것으로 센다.
                          missionTracker.mistake('메뉴');
                          setState(() => order.cart.remove(c));
                        },
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 16),
            KioskPanel(
              tinted: true,
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '총 수량',
                          style: TextStyle(
                            fontSize: 20,
                            color: ToneColors.mutedInk,
                          ),
                        ),
                      ),
                      Text(
                        '${order.totalCount}개',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: ToneColors.ink,
                        ),
                      ),
                    ],
                  ),
                  Divider(height: 24, color: tone.border),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '결제 금액',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: ToneColors.ink,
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
      ),
      bottom: Row(
        children: [
          Expanded(
            flex: 4,
            child: OutlinedButton(
              style: cafeSoftOutlinedStyle(context),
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
              style: cafeFilledStyle(),
              onPressed: order.cart.isEmpty ? null : _toPayment,
              child: const Text('결제하기'),
            ),
          ),
        ],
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
          MenuPhoto(item: item.item, size: 60, temperature: item.temperature),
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
                              color: ToneColors.ink,
                            ),
                          ),
                          if (item.optionText.isNotEmpty)
                            Text(
                              item.optionText,
                              style: const TextStyle(
                                fontSize: 18,
                                color: ToneColors.mutedInk,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '이 메뉴 빼기',
                      iconSize: 28,
                      color: ToneColors.mutedInk,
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
                          color: ToneColors.ink,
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
