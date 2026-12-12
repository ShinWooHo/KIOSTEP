import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/format.dart';
import '../core/voice_service.dart';
import '../data/models.dart';
import 'practice_payment_device.dart';
import 'practice_tone.dart';

/// 결제 수단마다 다른, 결제기 앞에서 듣는 안내.
class _PayGuide {
  const _PayGuide({
    required this.readyText,
    required this.readyHint,
    this.processingText = '결제 중이에요. 잠시만 기다려 주세요.',
    this.removeText,
    this.removeHint,
  });

  /// 결제기 앞에서 처음 듣는 안내와, 연습용으로 무엇을 누르면 되는지.
  final String readyText;
  final String readyHint;

  /// 기계가 일하는 동안의 안내.
  final String processingText;

  /// 결제 뒤에 다시 가져가야 하는 것(카드)이 있을 때의 안내.
  final String? removeText;
  final String? removeHint;

  static _PayGuide of(PayMethod method) => switch (method) {
    PayMethod.card => const _PayGuide(
      readyText: '카드를 투입구에 끝까지 꽂아 주세요.',
      readyHint: '카드 그림을 눌러 꽂아 보세요',
      removeText: '결제가 끝났어요. 카드를 뽑아 주세요.',
      removeHint: '카드 그림을 눌러 뽑아 보세요',
    ),
    PayMethod.phone => const _PayGuide(
      readyText: '휴대폰에서 결제 앱을 켜고, 결제기의 표시에 휴대폰을 대 주세요.',
      readyHint: '휴대폰 그림을 눌러 결제기에 대 보세요',
    ),
    PayMethod.coupon => const _PayGuide(
      readyText: '휴대폰에 쿠폰 바코드를 띄우고, 빨간 불빛이 나오는 스캐너에 비춰 주세요.',
      readyHint: '휴대폰 그림을 눌러 스캐너에 대 보세요',
      processingText: '쿠폰을 읽고 있어요. 잠시만 기다려 주세요.',
    ),
  };
}

enum _PayPhase { ready, processing, remove }

/// 결제기 앞 동작을 흉내 내는 창(패스트푸드 키오스크가 쓴다. 카페의 결제기 창과 같은 모양이고,
/// 결제기 그림은 카페·영화관과 같은 [PracticePaymentDevice]다).
/// 꽂기·대기·비추기 → 결제 중 → (카드면) 뽑기 순서로 넘어가고, 끝나면 [work]의 결과를 돌려준다.
/// "결제 취소"를 누르면 null을 돌려준다.
class PayTerminalDialog<T> extends StatefulWidget {
  const PayTerminalDialog({
    super.key,
    required this.method,
    required this.amount,
    required this.color,
    required this.work,
    this.auto = false,
  });

  final PayMethod method;
  final int amount;

  /// 가게 색. 그림과 글씨, 진행 막대에 쓴다.
  final Color color;

  /// 말로 결제 수단을 골랐을 때. 꽂기·뽑기를 누르지 않아도 잠시 뒤 저절로 이어진다.
  final bool auto;

  /// '결제 중' 동안 실제로 하는 일.
  final Future<T> Function() work;

  @override
  State<PayTerminalDialog<T>> createState() => _PayTerminalDialogState<T>();
}

class _PayTerminalDialogState<T> extends State<PayTerminalDialog<T>> {
  _PayPhase _phase = _PayPhase.ready;
  T? _result;
  final Completer<void> _progressDone = Completer<void>();

  _PayGuide get _guide => _PayGuide.of(widget.method);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _say(_text));
    if (widget.auto) _autoStep();
  }

  /// 안내를 들을 틈을 두고 지금 단계의 동작(꽂기, 뽑기)을 대신 한다.
  void _autoStep() {
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (mounted && _phase != _PayPhase.processing) _onDeviceTap();
    });
  }

  String get _text => switch (_phase) {
    _PayPhase.ready => _guide.readyText,
    _PayPhase.processing => _guide.processingText,
    _PayPhase.remove => _guide.removeText ?? '',
  };

  String? get _hint => switch (_phase) {
    _PayPhase.ready => _guide.readyHint,
    _PayPhase.processing => null,
    _PayPhase.remove => _guide.removeHint,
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
      // 진행 막대가 끝나고, 하던 일도 끝나야 다음으로 넘어간다.
      final result = await widget.work();
      await _progressDone.future;
      if (!mounted) return;
      _result = result;
      if (_guide.removeText != null) {
        _setPhase(_PayPhase.remove);
        if (widget.auto) _autoStep();
      } else {
        Navigator.of(context).pop(result);
      }
    } else if (_phase == _PayPhase.remove) {
      Navigator.of(context).pop(_result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.color;
    final tone = PracticePalette.of(context).brand(primary);
    final hint = _hint;
    final theme = Theme.of(context);
    // 결제기 그림은 테마의 주 색을 쓴다. 가게 색으로 맞춘다.
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(primary: primary),
      ),
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        backgroundColor: ToneColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tone.border),
        ),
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
                    color: ToneColors.ink,
                  ),
                ),
                const SizedBox(height: 16),
                PracticePaymentDevice(
                  action: switch (widget.method) {
                    PayMethod.card => PaymentDeviceAction.insert,
                    PayMethod.phone => PaymentDeviceAction.tap,
                    PayMethod.coupon => PaymentDeviceAction.scan,
                  },
                  icon: Icons.credit_card,
                  // 꽂혀(대어져) 있는 동안: 결제 중, 그리고 뽑기 전.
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
                      child: LinearProgressIndicator(
                        value: value,
                        minHeight: 12,
                        color: primary,
                        backgroundColor: tone.fill,
                      ),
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
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: primary,
                      backgroundColor: tone.fill,
                      side: BorderSide(color: tone.border, width: 1.3),
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('결제 취소'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
