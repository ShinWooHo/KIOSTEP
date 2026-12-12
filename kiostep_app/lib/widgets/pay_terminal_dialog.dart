import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/format.dart';
import '../core/voice_service.dart';
import '../data/models.dart';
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

/// 결제기 앞 동작을 흉내 내는 창(패스트푸드 키오스크가 쓴다. 카페의 결제기 창과 같은 모양이다).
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
    final tone = ToneColors.brand(primary);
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
                _PayDevice(
                  method: widget.method,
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

/// 결제기 그림. 수단마다 실제 동작이 다르다.
/// - 카드: 누르면 투입구로 내려가 반쯤 꽂힌다.
/// - 휴대폰 결제·쿠폰: 스마트폰을 옆에서 가져와 기계에 갖다 댄다([_HoldDevice]).
class _PayDevice extends StatelessWidget {
  const _PayDevice({
    required this.method,
    required this.inserted,
    required this.busy,
    required this.onTap,
  });

  final PayMethod method;
  final bool inserted;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // 그림 어디를 눌러도 되게 한다(손가락이 정확하지 않아도 되도록).
    return GestureDetector(
      key: const ValueKey('pay-device'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: method == PayMethod.card
          ? _CardSlotDevice(inserted: inserted, busy: busy)
          : _HoldDevice(
              scan: method == PayMethod.coupon,
              placed: inserted,
              busy: busy,
            ),
    );
  }
}

/// 기계 아래쪽의 상태 줄(불빛 + 글씨).
class _DeviceStatus extends StatelessWidget {
  const _DeviceStatus({required this.busy, required this.label});

  final bool busy;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: busy ? const Color(0xFFF2A900) : const Color(0xFF34A853),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          textScaler: TextScaler.noScaling,
          style: const TextStyle(fontSize: 18, color: Colors.white70),
        ),
      ],
    );
  }
}

/// 카드 결제기. 카드가 위에서 내려와 투입구에 반쯤 꽂힌다.
class _CardSlotDevice extends StatelessWidget {
  const _CardSlotDevice({required this.inserted, required this.busy});

  final bool inserted;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox(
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
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 132,
                height: 96,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: primary, width: 3),
                ),
                child: Icon(Icons.credit_card, size: 60, color: primary),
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
                  _DeviceStatus(busy: busy, label: busy ? '결제 중' : '카드 넣는 곳'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 스마트폰을 기계에 갖다 대는 그림. 꽂지 않는다.
///
/// 기계는 왼쪽에 정면으로 서 있고, 스마트폰은 오른쪽 아래에서 비스듬히 들고 있다가
/// 누르면 기계의 '대는 곳' 위로 옮겨 가 바로 선다. 대고 있는 동안에는
/// 결제기는 물결이 퍼지고, 스캐너는 빨간 줄이 바코드를 훑는다.
/// - [scan] false: 휴대폰 결제. 결제기의 접촉 표시에 휴대폰을 댄다.
/// - [scan] true: 쿠폰. 바코드를 띄운 휴대폰을 스캐너 불빛에 댄다.
class _HoldDevice extends StatefulWidget {
  const _HoldDevice({
    required this.scan,
    required this.placed,
    required this.busy,
  });

  final bool scan;
  final bool placed;
  final bool busy;

  @override
  State<_HoldDevice> createState() => _HoldDeviceState();
}

class _HoldDeviceState extends State<_HoldDevice>
    with SingleTickerProviderStateMixin {
  /// 대고 있는 동안만 도는 움직임(물결·훑는 줄).
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.busy) _pulse.repeat();
  }

  @override
  void didUpdateWidget(_HoldDevice old) {
    super.didUpdateWidget(old);
    if (widget.busy && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!widget.busy && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  static const _move = Duration(milliseconds: 450);
  static const _red = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final scan = widget.scan;
    final placed = widget.placed;

    // 기계에서 휴대폰을 대는 자리.
    final Widget target = scan
        ? Container(
            width: 104,
            height: 96,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _red, width: 2),
              boxShadow: [
                BoxShadow(
                  color: _red.withValues(alpha: widget.busy ? 0.9 : 0.45),
                  blurRadius: widget.busy ? 18 : 8,
                ),
              ],
            ),
            alignment: Alignment.center,
            // 스캐너 유리 안쪽의 빨간 불빛.
            child: Container(width: 84, height: 4, color: _red),
          )
        : SizedBox(
            width: 104,
            height: 96,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 대고 있는 동안 퍼지는 물결.
                if (widget.busy)
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, _) => Container(
                      width: 56 + 48 * _pulse.value,
                      height: 56 + 48 * _pulse.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: 1 - _pulse.value,
                          ),
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                const Icon(Icons.contactless, size: 64, color: Colors.white),
              ],
            ),
          );

    final machine = Container(
      width: 150,
      height: 196,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2B2F36),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          // 글씨가 길어도 한 줄에 들어가게 줄인다.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              scan ? '바코드 스캐너' : '휴대폰 대는 곳',
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const Spacer(),
          target,
          const Spacer(),
          _DeviceStatus(
            busy: widget.busy,
            label: widget.busy ? (scan ? '읽는 중' : '결제 중') : '대기 중',
          ),
        ],
      ),
    );

    // 손에 든 스마트폰. 쿠폰이면 화면에 바코드가 떠 있다.
    final phone = Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 92,
        height: 136,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: primary, width: 4),
        ),
        child: Column(
          children: [
            // 수화부
            Container(
              margin: const EdgeInsets.only(top: 6),
              width: 26,
              height: 5,
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Expanded(
              child: scan
                  ? Stack(
                      alignment: Alignment.center,
                      children: [
                        const _Barcode(),
                        // 읽는 동안 바코드를 위아래로 훑는 빨간 줄.
                        if (widget.busy)
                          AnimatedBuilder(
                            animation: _pulse,
                            builder: (_, _) => Align(
                              alignment: Alignment(
                                0,
                                (_pulse.value * 2 - 1) * 0.55,
                              ),
                              child: Container(
                                width: 70,
                                height: 3,
                                color: _red,
                              ),
                            ),
                          ),
                      ],
                    )
                  : Icon(Icons.credit_card, size: 44, color: primary),
            ),
            Text(
              scan ? '쿠폰' : '페이',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: primary,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    return SizedBox(
      height: 210,
      child: Center(
        // 화면이 넓어도 기계와 휴대폰 사이가 벌어지지 않게 폭을 정해 둔다.
        child: SizedBox(
          width: 292,
          child: Stack(
            children: [
              Align(alignment: Alignment.centerLeft, child: machine),
              // 스마트폰: 오른쪽에서 비스듬히 들고 있다가, 대는 곳 위로 옮겨 가 바로 선다.
              // 기계와 같은 크기의 칸에 넣어, 댔을 때 대는 곳 한가운데에 오게 한다.
              AnimatedAlign(
                duration: _move,
                curve: Curves.easeInOut,
                alignment: placed
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: SizedBox(
                  width: 150,
                  height: 196,
                  child: Center(
                    child: AnimatedRotation(
                      duration: _move,
                      curve: Curves.easeInOut,
                      turns: placed ? 0 : 0.05,
                      child: AnimatedScale(
                        duration: _move,
                        curve: Curves.easeInOut,
                        // 기계 쪽으로 가져가면 살짝 멀어져 작아 보인다.
                        scale: placed ? 0.88 : 1,
                        child: phone,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 휴대폰 화면에 뜬 쿠폰 바코드(굵기가 다른 세로줄).
class _Barcode extends StatelessWidget {
  const _Barcode();

  static const _bars = [3.0, 1.5, 2.5, 1.5, 4.0, 1.5, 2.0, 3.0, 1.5, 2.5, 4.0];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final w in _bars)
          Container(
            width: w,
            height: 50,
            margin: const EdgeInsets.symmetric(horizontal: 1.3),
            color: Colors.black,
          ),
      ],
    );
  }
}
