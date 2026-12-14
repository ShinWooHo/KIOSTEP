import 'package:material_ui/material_ui.dart';

/// 결제기 앞에서 하는 동작의 종류. 실제 기계에서 수단마다 다르다.
enum PaymentDeviceAction {
  /// 카드를 투입구에 꽂았다가, 결제가 끝나면 뽑는다.
  insert,

  /// 휴대폰을 결제기의 접촉 표시에 갖다 댄다(꽂지 않는다).
  tap,

  /// 쿠폰 바코드를 스캐너의 빨간 불빛에 비춘다.
  scan,
}

/// 결제기 그림. 수단마다 실제 동작이 다르다.
/// - 카드: 누르면 투입구로 내려가 반쯤 꽂힌다.
/// - 휴대폰 결제·쿠폰: 스마트폰을 옆에서 가져와 기계에 갖다 댄다([_HoldDevice]).
class PracticePaymentDevice extends StatelessWidget {
  const PracticePaymentDevice({
    super.key,
    required this.action,
    required this.icon,
    required this.inserted,
    required this.busy,
    required this.onTap,
    this.scanLabel = '쿠폰',
  });

  final PaymentDeviceAction action;
  final IconData icon;
  final bool inserted;
  final bool busy;
  final VoidCallback? onTap;
  final String scanLabel;

  @override
  Widget build(BuildContext context) {
    // 그림 어디를 눌러도 되게 한다(손가락이 정확하지 않아도 되도록).
    return GestureDetector(
      key: const ValueKey('pay-device'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: action == PaymentDeviceAction.insert
          ? _CardSlotDevice(icon: icon, inserted: inserted, busy: busy)
          : _HoldDevice(
              scan: action == PaymentDeviceAction.scan,
              scanLabel: scanLabel,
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
  const _CardSlotDevice({
    required this.icon,
    required this.inserted,
    required this.busy,
  });

  final IconData icon;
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
    required this.scanLabel,
    required this.placed,
    required this.busy,
  });

  final bool scan;
  final String scanLabel;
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
              scan ? widget.scanLabel : '페이',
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
