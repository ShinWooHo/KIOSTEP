part of 'credit_shop_screen.dart';

class _ConfirmExchange extends StatefulWidget {
  const _ConfirmExchange({
    required this.product,
    required this.remaining,
    required this.submit,
  });
  final ShopProduct product;
  final int remaining;
  final Future<ExchangeResult?> Function() submit;
  @override
  State<_ConfirmExchange> createState() => _ConfirmExchangeState();
}

class _ConfirmExchangeState extends State<_ConfirmExchange> {
  bool _pending = false;

  Future<void> _confirm() async {
    if (_pending) return;
    setState(() => _pending = true);
    final result = await widget.submit();
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_pending,
    child: AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      title: const RecordText('교환권으로 바꿀까요?'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          RecordText(widget.product.name, style: _name),
          const Divider(height: 24, color: NotebookPaper.rule),
          _ReceiptLine('사용할 크레딧', credits(widget.product.cost)),
          const SizedBox(height: 8),
          _ReceiptLine('교환 후 예상 잔액', credits(widget.remaining)),
          const SizedBox(height: 16),
          const _Notice('바꾼 뒤에는 되돌릴 수 없어요.'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _pending ? null : () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          style: _buttonStyle,
          onPressed: _pending ? null : _confirm,
          child: Text(_pending ? '바꾸는 중…' : '바꾸기'),
        ),
      ],
    ),
  );
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: 12,
    runSpacing: 2,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      RecordText(label, style: _detail),
      RecordText(value, style: _name),
    ],
  );
}

class _ExchangeReceipt extends StatelessWidget {
  const _ExchangeReceipt(this.result);
  final ExchangeResult result;
  @override
  Widget build(BuildContext context) {
    const check = Icon(Icons.check_circle, color: statGreen, size: 38);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final mark = reduceMotion
        ? check
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: .82, end: 1),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: check,
          );
    const heading = RecordText('교환권으로 바꿨어요');
    final compact =
        MediaQuery.sizeOf(context).height <
        MediaQuery.textScalerOf(context).scale(520);
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      title: compact
          ? Row(
              children: [
                mark,
                const SizedBox(width: 10),
                const Expanded(child: heading),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [mark, const SizedBox(height: 8), heading],
            ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RecordText(result.productName, style: _name),
          const SizedBox(height: 12),
          const RecordText('교환권 번호', style: _detail),
          RecordText(result.voucherCode, style: _name),
          const Divider(height: 24, color: NotebookPaper.rule),
          _ReceiptLine('남은 크레딧', credits(result.balance)),
          const SizedBox(height: 14),
          const _Notice(_demo),
        ],
      ),
      actions: [
        FilledButton(
          style: _buttonStyle,
          onPressed: () => Navigator.pop(context),
          child: const Text('확인'),
        ),
      ],
    );
  }
}
