part of 'cinema_kiosk.dart';

const _choiceDuration = Duration(milliseconds: 420);
const _approvalDuration = Duration(milliseconds: 1500);
const _ejectDuration = Duration(milliseconds: 350);
const _trainingVoucher = '4826';
const _amountOutline = Color(0xff898489);

enum _TerminalPhase { ready, processing, takeCard, ejecting }

enum _CinemaTender {
  mobile(
    label: '휴대폰 결제',
    description: '삼성페이 · 애플페이',
    icon: Icons.smartphone,
    device: PaymentDeviceAction.tap,
    guide: '휴대폰을 결제기의 접촉 표시에 대 주세요.',
    actionLabel: '휴대폰 대기',
    processing: '휴대폰 결제를 승인하고 있어요.',
    names: [
      '휴대폰',
      '휴대전화',
      '핸드폰',
      '삼성페이',
      '삼성월렛',
      '애플페이',
      'samsungpay',
      'applepay',
    ],
    actionWords: ['대기', '대줘', '대주', '대요', '댈', '갖다', '태그'],
  ),
  card(
    label: '카드 결제',
    description: '신용카드 · 체크카드',
    icon: Icons.credit_card,
    device: PaymentDeviceAction.insert,
    guide: '카드를 투입구에 꽂아 주세요.',
    actionLabel: '카드 꽂기',
    processing: '카드를 승인하고 있어요.',
    names: ['카드', '신용', '체크'],
    actionWords: ['꽂', '꼽', '넣', '삽입'],
  ),
  qr(
    label: 'QR 간편결제',
    description: 'QR 코드 · 바코드 스캔',
    icon: Icons.qr_code_2,
    device: PaymentDeviceAction.scan,
    guide: '휴대폰의 결제 코드를 스캐너에 비춰 주세요.',
    actionLabel: '결제 코드 비추기',
    processing: '결제 코드를 읽고 있어요.',
    names: ['qr', '큐알', '큐아르', '바코드', '스캔'],
    actionWords: ['비추', '비춰', '스캔', '읽', '인식'],
  ),
  voucher(
    label: '영화관람권',
    description: '관람권 번호 입력',
    icon: Icons.confirmation_number_outlined,
    guide: '화면에 보이는 연습용 관람권 번호를 입력해 주세요.',
    actionLabel: '관람권 사용하기',
    processing: '관람권 번호를 확인하고 있어요.',
    names: ['관람권', '예매권', '교환권', '쿠폰'],
    actionWords: ['사용', '등록'],
  );

  const _CinemaTender({
    required this.label,
    required this.description,
    required this.icon,
    this.device,
    required this.guide,
    required this.actionLabel,
    required this.processing,
    required this.names,
    required this.actionWords,
  });
  final String label;
  final String description;
  final IconData icon;
  final PaymentDeviceAction? device;
  final String guide;
  final String actionLabel;
  final String processing;
  final List<String> names;
  final List<String> actionWords;

  String get receiptLabel => this == voucher ? '영화관람권 사용 완료' : '$label 완료';

  static _CinemaTender? fromSpeech(String heard) {
    // '휴대폰으로 QR 결제'처럼 기기와 수단을 함께 말하면 구체적인 수단을 고른다.
    return const [
      voucher,
      qr,
      mobile,
      card,
    ].where((m) => VoiceMatch.hasAny(heard.toLowerCase(), m.names)).firstOrNull;
  }
}

class _CheckoutEntrance extends StatelessWidget {
  const _CheckoutEntrance({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, value, content) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 8),
          child: content,
        ),
      ),
    );
  }
}

class _CheckoutAmount extends StatelessWidget {
  const _CheckoutAmount(this.amount, {this.light = false});
  final int amount;
  final bool light;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    decoration: BoxDecoration(
      color: light ? _paper : _theater,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: light ? _amountOutline : _line, width: 1.2),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        Text(
          '결제 금액',
          style: TextStyle(
            fontSize: 18,
            color: light ? ToneColors.mutedInk : Colors.white,
          ),
        ),
        Text(
          won(amount),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: light ? _theater : _gold,
          ),
        ),
      ],
    ),
  );
}

class _TenderChoice extends StatelessWidget {
  const _TenderChoice({
    required this.method,
    required this.selected,
    required this.onTap,
    required this.onAnimationEnd,
  });
  final _CinemaTender method;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onAnimationEnd;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    enabled: onTap != null,
    child: AnimatedContainer(
      duration: _choiceDuration,
      curve: Curves.easeOutCubic,
      onEnd: onAnimationEnd,
      decoration: BoxDecoration(
        color: selected ? _cinemaTone(context).fill : Colors.white,
        borderRadius: BorderRadius.circular(ToneColors.radius),
        border: Border.all(
          color: _cinemaTone(context).border,
          width: PracticePalette.of(context).isClassic ? 1.2 : 2,
        ),
        boxShadow: selected ? const [] : PracticePalette.of(context).shadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(ToneColors.radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                _CinemaDot(method.icon, size: 42),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        method.label,
                        style: const TextStyle(
                          color: _theater,
                          fontSize: 22,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        method.description,
                        style: const TextStyle(
                          color: ToneColors.mutedInk,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle : Icons.chevron_right,
                  color: selected ? _wine : ToneColors.mutedInk,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
