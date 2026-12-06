import 'package:material_ui/material_ui.dart';

import '../../widgets/notebook_page.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import '../../core/format.dart';
import '../../data/credit_repository.dart';

/// F-CR03 크레딧샵. 모은 크레딧을 교환권(네이버페이, GS25)으로 바꾸고, 바꾼 교환권을 본다.
/// 시연용이라 교환권 번호는 가짜이고 실제로 쓸 수는 없다.
class CreditShopScreen extends StatefulWidget {
  const CreditShopScreen({
    super.key,
    required this.memberId,
    required this.ageVerified,
    this.repository,
  });

  final int memberId;

  /// 나이 확인이 유효한지. 유효하지 않으면 바꿀 수 없다고 미리 알린다.
  final bool ageVerified;

  /// 테스트에서 가짜 서버를 넣는 자리.
  final CreditRepository? repository;

  @override
  State<CreditShopScreen> createState() => _CreditShopScreenState();
}

class _CreditShopScreenState extends State<CreditShopScreen> {
  late final CreditRepository _repository =
      widget.repository ?? CreditRepository();

  CreditSummary? _credit;
  List<ShopProduct>? _products;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final credit = await _repository.fetch(widget.memberId);
    final products = await _repository.products();
    if (!mounted) return;
    setState(() {
      _credit = credit;
      _products = products;
      _loading = false;
    });
  }

  /// 한 번 물어본 뒤 바꾼다. 되돌릴 수 없기 때문이다.
  Future<void> _exchange(ShopProduct product) async {
    final yes = await showNotebookDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(
          '${product.name}으로 바꿀까요?',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        content: Text(
          '${credits(product.cost)}을 써요. 바꾼 뒤에는 되돌릴 수 없어요.',
          style: const TextStyle(fontSize: 20),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('아니요', style: TextStyle(fontSize: 20)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('바꾸기', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      final result = await _repository.exchange(widget.memberId, product.id);
      if (!mounted) return;
      await showNotebookDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text(
            '교환권으로 바꿨어요',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(result.productName, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 10),
              const Text('교환권 번호', style: TextStyle(fontSize: 18)),
              Text(
                result.voucherCode,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '연습용 번호라 실제 매장에서는 쓸 수 없어요.',
                style: TextStyle(fontSize: 18, color: NotebookPaper.mutedInk),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('확인', style: TextStyle(fontSize: 20)),
            ),
          ],
        ),
      );
      await _load();
    } on CreditException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message, style: const TextStyle(fontSize: 20)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final credit = _credit;
    final products = _products;
    final Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (credit == null || products == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '서버에 연결하지 못했어요.\n잠시 후 다시 들어와 주세요.',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
        ),
      );
    } else {
      final vouchers = [
        for (final e in credit.entries)
          if (e.isExchange) e,
      ];
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BalanceCard(balance: credit.balance),
          if (!widget.ageVerified) ...[
            const SizedBox(height: 12),
            Text(
              '교환권은 얼굴로 나이를 확인한 뒤에 바꿀 수 있어요.',
              style: theme.textTheme.bodyLarge,
            ),
          ],
          const SizedBox(height: 20),
          Text('교환권', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final p in products) ...[
            _ProductTile(
              product: p,
              // 모자라거나 나이 확인이 안 됐으면 누를 수 없다.
              lack: p.cost - credit.balance,
              enabled: widget.ageVerified,
              onTap: () => _exchange(p),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
          Text('내 교환권', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          if (vouchers.isEmpty)
            Text('아직 바꾼 교환권이 없어요.', style: theme.textTheme.bodyLarge)
          else
            for (final v in vouchers) ...[
              NotebookCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      v.description,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (v.voucherCode case final code?)
                      Text(code, style: const TextStyle(fontSize: 18)),
                    Text(
                      '${v.createdAt.month}월 ${v.createdAt.day}일에 바꿈',
                      style: const TextStyle(
                        fontSize: 17,
                        color: NotebookPaper.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      );
    }
    return NotebookPage(
      title: '🎁 크레딧샵',
      guide: '모은 크레딧을 교환권으로 바꿔요.',
      child: body,
    );
  }
}

/// 맨 위의 가진 크레딧.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: NotebookTheme.mint,
        borderRadius: NotebookTheme.radius,
        border: Border.all(color: NotebookPaper.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '내 크레딧',
            style: TextStyle(fontSize: 20, color: NotebookTheme.greenInk),
          ),
          Text(
            credits(balance),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: NotebookPaper.ink,
            ),
          ),
          const Text(
            '오늘의 미션을 해내면 하루에 한 번 쌓여요.',
            style: TextStyle(fontSize: 18, color: NotebookTheme.greenInk),
          ),
        ],
      ),
    );
  }
}

/// 교환권 한 가지. 크레딧이 모자라면 얼마나 모자란지 보여 준다.
class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.lack,
    required this.enabled,
    required this.onTap,
  });

  final ShopProduct product;

  /// 모자란 크레딧. 0 이하면 바꿀 수 있다.
  final int lack;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final can = enabled && lack <= 0;
    return NotebookCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.emoji,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 30),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: NotebookPaper.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            lack > 0
                ? '${credits(product.cost)} · ${credits(lack)} 모자라요'
                : credits(product.cost),
            style: const TextStyle(fontSize: 18, color: NotebookPaper.mutedInk),
          ),
          const SizedBox(height: 10),
          FilledButton(onPressed: can ? onTap : null, child: const Text('바꾸기')),
        ],
      ),
    );
  }
}
