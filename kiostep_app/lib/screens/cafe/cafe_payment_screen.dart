import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../core/format.dart';
import '../../core/voice_service.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/cafe_repository.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mission_tracker.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_dining_screen.dart';
import 'cafe_done_screen.dart';
import 'cafe_widgets.dart';

/// 결제 수단 하나와, 결제기 앞에서 해야 하는 동작 안내.
class _PayMethod {
  const _PayMethod({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.readyText,
    required this.readyHint,
    this.removeText,
    this.removeHint,
  });

  final IconData icon;
  final String label;
  final String subtitle;

  /// 결제기 앞에서 처음 듣는 안내와, 연습용으로 무엇을 누르면 되는지.
  final String readyText;
  final String readyHint;

  /// 결제 뒤에 다시 가져가야 하는 것(카드)이 있을 때의 안내.
  final String? removeText;
  final String? removeHint;
}

/// 카페 연습 4단계: 결제 수단 선택 → 결제기 동작 → 주문 완료. 실제 결제는 없음.
class CafePaymentScreen extends StatelessWidget {
  const CafePaymentScreen({super.key, required this.order});

  final CafeOrder order;

  static const _methods = [
    _PayMethod(
      icon: Icons.credit_card,
      label: '카드 결제',
      subtitle: '신용·체크카드',
      readyText: '카드를 투입구에 끝까지 꽂아 주세요.',
      readyHint: '카드 그림을 눌러 꽂아 보세요',
      removeText: '결제가 끝났어요. 카드를 뽑아 주세요.',
      removeHint: '카드 그림을 눌러 뽑아 보세요',
    ),
    _PayMethod(
      icon: Icons.smartphone,
      label: '휴대폰 결제',
      subtitle: '삼성페이·카카오페이 등',
      readyText: '휴대폰을 결제기에 가까이 대 주세요.',
      readyHint: '휴대폰 그림을 눌러 대 보세요',
    ),
    _PayMethod(
      icon: Icons.qr_code_2,
      label: '쿠폰 사용',
      subtitle: '기프티콘·모바일 쿠폰',
      readyText: '쿠폰 바코드를 아래 스캐너에 비춰 주세요.',
      readyHint: '쿠폰 그림을 눌러 비춰 보세요',
    ),
  ];

  /// 주문을 서버에 보내고(F-C03), 미션 중이면 채점해 결과를 남긴다(F-MS01).
  Future<CafeDoneResult> _submit(
    _PayMethod method,
    Mission? mission,
    int elapsedSec,
  ) async {
    // 서버에 못 붙으면 주문번호 없이(로컬 번호로) 진행한다.
    final orderId = await CafeRepository().submitOrder(order);
    final grade = mission == null
        ? null
        : gradeCafeMission(mission, order, elapsedSec);
    if (mission != null && grade != null) {
      await MissionRepository().saveResult(
        mission: mission,
        grade: grade,
        cafeOrderId: orderId,
        steps: missionTracker.finish(wrongSteps: grade.wrongSteps),
      );
    }
    return CafeDoneResult(
      orderNo: orderId?.toString() ?? '127',
      payLabel: method.label,
      grade: grade,
    );
  }

  Future<void> _pay(BuildContext context, _PayMethod method) async {
    sayTap(context, method.label);
    // 미션 중이면 결제 수단을 누른 순간까지를 걸린 시간으로 본다.
    final mission = currentMission.value;
    final elapsedSec = missionElapsedSec;

    final result = await showDialog<CafeDoneResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Theme(
        data: order.layout.themed(Theme.of(context)),
        child: _PayTerminalDialog(
          method: method,
          amount: order.totalPrice,
          work: () => _submit(method, mission, elapsedSec),
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CafeDoneScreen(order: order, result: result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = order.layout.color;
    return CafeKioskTheme(
      layout: order.layout,
      child: KioskScaffold(
        title: '결제',
        guide: '${won(order.totalPrice)}을 어떻게 내시겠어요?',
        step: 4,
        totalSteps: CafeDiningScreen.totalSteps,
        brand: order.layout.storeName,
        stepLabels: cafeStepLabels,
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '결제 금액',
                      style: TextStyle(fontSize: 22, color: Colors.white),
                    ),
                  ),
                  Text(
                    won(order.totalPrice),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '결제 수단을 선택해 주세요',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            for (final m in _methods) ...[
              KioskPanel(
                onTap: () => _pay(context, m),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: 0.10),
                      ),
                      child: Icon(m.icon, size: 36, color: color),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.label,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            m.subtitle,
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 36, color: color),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}

enum _PayPhase { ready, processing, remove }

/// 결제기 앞 동작을 흉내 내는 창.
/// 꽂기(대기) → 결제 중 → (카드면) 뽑기 순서로 넘어가고, 끝나면 결과를 돌려준다.
class _PayTerminalDialog extends StatefulWidget {
  const _PayTerminalDialog({
    required this.method,
    required this.amount,
    required this.work,
  });

  final _PayMethod method;
  final int amount;

  /// '결제 중' 동안 실제로 하는 일(주문 전송·채점).
  final Future<CafeDoneResult> Function() work;

  @override
  State<_PayTerminalDialog> createState() => _PayTerminalDialogState();
}

class _PayTerminalDialogState extends State<_PayTerminalDialog> {
  static const _processingText = '결제 중이에요. 잠시만 기다려 주세요.';

  _PayPhase _phase = _PayPhase.ready;
  CafeDoneResult? _result;
  final Completer<void> _progressDone = Completer<void>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _say(_text));
  }

  String get _text => switch (_phase) {
    _PayPhase.ready => widget.method.readyText,
    _PayPhase.processing => _processingText,
    _PayPhase.remove => widget.method.removeText ?? '',
  };

  String? get _hint => switch (_phase) {
    _PayPhase.ready => widget.method.readyHint,
    _PayPhase.processing => null,
    _PayPhase.remove => widget.method.removeHint,
  };

  /// 실제 결제기처럼 안내를 소리 내어 읽는다(음성 안내를 켰을 때만).
  void _say(String text) {
    if (!mounted || text.isEmpty) return;
    if (AppSettingsScope.of(context).voiceGuideEnabled) voice.speak(text);
  }

  void _setPhase(_PayPhase phase) {
    setState(() => _phase = phase);
    _say(_text);
  }

  Future<void> _onDeviceTap() async {
    if (_phase == _PayPhase.ready) {
      _setPhase(_PayPhase.processing);
      // 진행 막대가 끝나고, 주문 전송도 끝나야 다음으로 넘어간다.
      final result = await widget.work();
      await _progressDone.future;
      if (!mounted) return;
      _result = result;
      if (widget.method.removeText != null) {
        _setPhase(_PayPhase.remove);
      } else {
        Navigator.of(context).pop(result);
      }
    } else if (_phase == _PayPhase.remove) {
      Navigator.of(context).pop(_result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final hint = _hint;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.method.label} · ${won(widget.amount)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 16),
              _PayDevice(
                icon: widget.method.icon,
                // 꽂혀 있는 동안: 결제 중, 그리고 뽑기 전.
                inserted: _phase != _PayPhase.ready,
                busy: _phase == _PayPhase.processing,
                onTap: _phase == _PayPhase.processing ? null : _onDeviceTap,
              ),
              const SizedBox(height: 12),
              if (_phase == _PayPhase.processing)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1800),
                  onEnd: () {
                    if (!_progressDone.isCompleted) _progressDone.complete();
                  },
                  builder: (_, value, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: value, minHeight: 12),
                  ),
                )
              else if (hint != null)
                Text(
                  '👆 $hint',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),
              if (_phase == _PayPhase.ready) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('결제 취소'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 결제기 그림. 카드(또는 휴대폰·쿠폰)를 누르면 결제기 쪽으로 내려가 꽂힌다.
class _PayDevice extends StatelessWidget {
  const _PayDevice({
    required this.icon,
    required this.inserted,
    required this.busy,
    required this.onTap,
  });

  final IconData icon;
  final bool inserted;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    // 그림 어디를 눌러도 되게 한다(손가락이 정확하지 않아도 되도록).
    return GestureDetector(
      key: const ValueKey('pay-device'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 210,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // 들고 있는 카드. 꽂히면 아래로 내려가 결제기에 반쯤 가려진다.
            AnimatedPositioned(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              top: inserted ? 62 : 0,
              child: Material(
                color: Colors.white,
                elevation: inserted ? 0 : 6,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 132,
                  height: 96,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: primary, width: 3),
                  ),
                  child: Icon(icon, size: 60, color: primary),
                ),
              ),
            ),
            // 결제기 몸통. 카드보다 위에 그려 꽂힌 것처럼 보이게 한다.
            Positioned(
              bottom: 0,
              child: Container(
                width: 220,
                height: 100,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B2F36),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    // 투입구
                    Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: busy
                                ? const Color(0xFFF2A900)
                                : const Color(0xFF34A853),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          busy ? '결제 중' : '결제기',
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
