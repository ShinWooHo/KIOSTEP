import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/screens/common/credit_shop_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../../core/format.dart';
import '../../data/credit_repository.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import '../../widgets/stat_widgets.dart'
    show RecordPage, RecordText, statGreen, statOrange;
import 'face_check_dialog.dart';

part 'credit_shop_dialogs.dart';

typedef _Voucher = ({String name, String? code, DateTime? date});

const _heading = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.w800,
  color: NotebookPaper.ink,
);
const _name = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.w700,
  color: NotebookPaper.ink,
);
const _detail = TextStyle(
  fontSize: 17,
  height: 1.4,
  color: NotebookPaper.mutedInk,
);
const _demo = '연습용 교환권으로 실제 매장에서는 사용할 수 없어요.';
const _ageNotice = '나이 확인 후 교환할 수 있어요.';
const _buttonStyle = ButtonStyle(visualDensity: VisualDensity.standard);
const _mint = Color(0xFFE6EFE6);

class CreditShopScreen extends StatefulWidget {
  const CreditShopScreen({
    super.key,
    required this.memberId,
    required this.ageVerified,
    this.repository,
    this.onAgeVerificationChanged,
  });

  final int memberId;
  final bool ageVerified;
  final CreditRepository? repository;
  final ValueChanged<bool>? onAgeVerificationChanged;

  @override
  State<CreditShopScreen> createState() => _CreditShopScreenState();
}

class _CreditShopScreenState extends State<CreditShopScreen> {
  late final _repository = widget.repository ?? CreditRepository();
  int? _balance;
  List<_Voucher> _vouchers = [];
  List<ShopProduct>? _products;
  bool _loading = true;
  bool _exchangeOpen = false;
  late bool _verified = widget.ageVerified;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (credit, products) = await (
      _repository.fetch(widget.memberId),
      _repository.products(),
    ).wait;
    if (!mounted) return;
    setState(() {
      if (credit != null) {
        _applyLedger(credit);
      } else if (!_vouchers.any((v) => v.date == null)) {
        _balance = null;
      }
      _products = products;
      _loading = false;
    });
  }

  void _applyLedger(CreditSummary credit) {
    final entries = [
      for (final entry in credit.entries)
        if (entry.isExchange)
          (
            name: entry.description,
            code: entry.voucherCode,
            date: entry.createdAt,
          ),
    ];
    final codes = entries.map((entry) => entry.code).toSet();
    // 발급 직후의 조회에 새 번호가 아직 없으면 확정된 수량과 잔액을 유지한다.
    if (_vouchers.any((v) => v.date == null && !codes.contains(v.code))) {
      return;
    }
    _balance = credit.balance;
    _vouchers = entries;
  }

  Future<void> _refreshLedger() async {
    final previous = _vouchers;
    final credit = await _repository.fetch(widget.memberId);
    if (mounted && credit != null && identical(previous, _vouchers)) {
      setState(() => _applyLedger(credit));
    }
  }

  void _setVerified(bool verified) {
    setState(() => _verified = verified);
    widget.onAgeVerificationChanged?.call(verified);
  }

  Future<void> _verifyAge() async {
    if (_verified || _verifying || _exchangeOpen) return;
    setState(() => _verifying = true);
    try {
      final verified = await showFaceCheckDialog(
        context,
        memberId: widget.memberId,
      );
      if (mounted && verified) _setVerified(true);
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _exchange(ShopProduct product) async {
    final balance = _balance;
    if (_exchangeOpen ||
        !_verified ||
        balance == null ||
        balance < product.cost) {
      return;
    }
    setState(() => _exchangeOpen = true);
    try {
      CreditException? error;
      final result = await showNotebookDialog<ExchangeResult>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ConfirmExchange(
          product: product,
          remaining: balance - product.cost,
          submit: () async {
            try {
              return await _repository.exchange(widget.memberId, product.id);
            } on CreditException catch (e) {
              error = e;
            } catch (_) {
              error = const CreditException(
                '교환 결과를 확인하지 못했어요. 잔액과 내 교환권을 다시 확인해 주세요.',
              );
            }
            return null;
          },
        ),
      );
      if (!mounted) return;
      if (error != null) {
        if (error!.statusCode == 403) _setVerified(false);
        await showNotebookDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            scrollable: true,
            title: const RecordText('교환 안내'),
            content: RecordText(error!.message),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('확인'),
              ),
            ],
          ),
        );
        if (mounted) {
          if (error!.statusCode == 403) {
            await _refreshLedger();
          } else {
            await _load();
          }
        }
      } else if (result != null) {
        setState(() {
          _balance = result.balance;
          _vouchers = [
            (name: result.productName, code: result.voucherCode, date: null),
            ..._vouchers.where((v) => v.code != result.voucherCode),
          ];
        });
        unawaited(_refreshLedger());
        await showNotebookDialog<void>(
          context: context,
          builder: (_) => _ExchangeReceipt(result),
        );
      }
    } finally {
      if (mounted) setState(() => _exchangeOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.CreditShopScreen(memberId: widget.memberId, ageVerified: widget.ageVerified, repository: widget.repository, onAgeVerificationChanged: widget.onAgeVerificationChanged);
    final balance = _balance;
    final products = _products;
    final Widget body;
    if (_loading) {
      body = const Center(
        child: CircularProgressIndicator(semanticsLabel: '크레딧샵 불러오는 중'),
      );
    } else if (balance == null || products == null) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RecordText('서버에 연결하지 못했어요.', style: _name),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('다시 불러오기'),
                onPressed: () {
                  if (_loading) return;
                  setState(() => _loading = true);
                  _load();
                },
              ),
            ],
          ),
        ),
      );
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RecordText('내 크레딧', style: _heading),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: credits(balance).split(' ').first,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: statGreen,
                    ),
                  ),
                  const TextSpan(text: ' 크레딧', style: _name),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const RecordText(
              '나이 확인 후 오늘의 미션에 성공하면 하루 한\u00a0번 적립돼요.',
              semanticsLabel: '나이 확인 후 오늘의 미션에 성공하면 하루 한 번 적립돼요.',
              style: _detail,
            ),
            const Divider(height: 36, color: NotebookPaper.rule),
            const RecordText('교환권', style: _heading),
            const SizedBox(height: 8),
            const _Notice(_demo),
            if (!_verified) ...[
              const SizedBox(height: 10),
              const _Notice(
                _ageNotice,
                icon: Icons.lock_outline,
                color: statOrange,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  onPressed: _verifying || _exchangeOpen ? null : _verifyAge,
                  child: const Text('나이 확인하기'),
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (products.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: RecordText('지금은 바꿀 수 있는 상품이 없어요.', style: _detail),
              ),
            for (final (i, product) in products.indexed) ...[
              if (i != 0) const Divider(height: 1, color: NotebookPaper.rule),
              _ProductRow(
                product: product,
                balance: balance,
                verified: _verified,
                onExchange: _exchangeOpen ? null : () => _exchange(product),
              ),
            ],
            const SizedBox(height: 16),
            _Vouchers(
              entries: _vouchers,
              onExpand: _vouchers.any((voucher) => voucher.date == null)
                  ? _refreshLedger
                  : null,
            ),
          ],
        ),
      );
    }
    return RecordPage(title: '크레딧샵', guide: '모은 크레딧을 교환권으로 바꿔요.', body: body);
  }
}

class _Notice extends StatelessWidget {
  const _Notice(
    this.message, {
    this.icon = Icons.info_outline,
    this.color = NotebookPaper.mutedInk,
  });
  final String message;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(icon, color: color, size: 20),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: RecordText(message, style: _detail.copyWith(color: color)),
      ),
    ],
  );
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.balance,
    required this.verified,
    required this.onExchange,
  });
  final ShopProduct product;
  final int balance;
  final bool verified;
  final VoidCallback? onExchange;

  // 권면액 필드가 없으므로 이름 끝에 명시된 원화 금액만 따로 표시한다.
  static final _amount = RegExp(r'\s*\(?([0-9][0-9,]*)\s*원(?:권)?\)?\s*$');

  @override
  Widget build(BuildContext context) {
    final match = _amount.firstMatch(product.name);
    final prefix = match == null
        ? product.name
        : product.name.substring(0, match.start).trimRight();
    final split = match != null && prefix.isNotEmpty;
    final brand = product.brand.toLowerCase();
    final (icon, color, tint) = switch (brand) {
      '네이버페이' ||
      'naverpay' => (Icons.account_balance_wallet_outlined, statGreen, _mint),
      'gs25' || 'cu' || '세븐일레븐' || '이마트24' => (
        Icons.storefront_outlined,
        NotebookPaper.pen,
        const Color(0xFFE6EBF5),
      ),
      _ => (
        Icons.confirmation_number_outlined,
        NotebookPaper.mutedInk,
        const Color(0xFFEDEAE3),
      ),
    };
    final lack = product.cost - balance;
    final Widget action = lack > 0
        ? RecordText(
            '${credits(lack).replaceAll(' ', '\u00a0')} 부족',
            semanticsLabel: '${credits(lack)} 부족',
            style: _detail.copyWith(
              color: statOrange,
              fontWeight: FontWeight.w700,
            ),
          )
        : verified
        ? FilledButton(
            style: _buttonStyle,
            key: ValueKey('exchange-${product.id}'),
            onPressed: onExchange,
            child: Text('바꾸기', semanticsLabel: '${product.name} 바꾸기'),
          )
        : const RecordText(
            '나이 확인 필요',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: statOrange,
            ),
          );
    final details = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 25, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecordText(split ? prefix : product.name, style: _name),
              if (split) RecordText('${match[1]}원권', style: _detail),
              const SizedBox(height: 4),
              RecordText(
                credits(product.cost),
                style: const TextStyle(fontSize: 17, color: NotebookPaper.ink),
              ),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: LayoutBuilder(
        builder: (context, size) {
          final scale = MediaQuery.textScalerOf(context);
          if (size.maxWidth < scale.scale(278)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [details, const SizedBox(height: 10), action],
            );
          }
          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: size.maxWidth * .36),
                child: action,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Vouchers extends StatefulWidget {
  const _Vouchers({required this.entries, this.onExpand});
  final List<_Voucher> entries;
  final VoidCallback? onExpand;
  @override
  State<_Vouchers> createState() => _VouchersState();
}

class _VouchersState extends State<_Vouchers> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    final header = Row(
      children: [
        const Icon(Icons.confirmation_number_outlined, color: statGreen),
        const SizedBox(width: 8),
        const Expanded(child: RecordText('내 교환권', style: _name)),
        RecordText(
          '${entries.length}개',
          style: _name.copyWith(color: statGreen),
        ),
        if (entries.isNotEmpty) ...[
          const SizedBox(width: 6),
          Icon(_expanded ? Icons.expand_less : Icons.expand_more),
        ],
      ],
    );
    return Material(
      color: _mint,
      borderRadius: NotebookTheme.radius,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (entries.isEmpty)
            Padding(padding: const EdgeInsets.all(14), child: header)
          else
            Semantics(
              button: true,
              expanded: _expanded,
              child: InkWell(
                onTap: () {
                  setState(() => _expanded = !_expanded);
                  if (_expanded) widget.onExpand?.call();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  child: header,
                ),
              ),
            ),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: RecordText('아직 바꾼 교환권이 없어요.', style: _detail),
            )
          else if (_expanded)
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(height: 12, color: NotebookPaper.rule),
                    RecordText(entry.name, style: _name),
                    const SizedBox(height: 4),
                    if (entry.date case final date?)
                      RecordText(_exchangeDate(date.toLocal()), style: _detail),
                    if (entry.code case final code?)
                      RecordText('교환권 번호 $code', style: _detail),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String _exchangeDate(DateTime date) =>
      '교환일 ${date.year}년 ${date.month}월 ${date.day}일';
}
