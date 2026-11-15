import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/responsive.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/cafe_repository.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_cart_screen.dart';
import 'cafe_dining_screen.dart';
import 'cafe_option_sheet.dart';

/// 카페 연습 2단계: 메뉴 고르기 (분류 + 메뉴 + 아래 장바구니 바).
/// 분류 위치(위/왼쪽)와 메뉴 모양(격자/목록)은 이번 연습의 화면 구성을 따른다.
class CafeMenuScreen extends StatefulWidget {
  const CafeMenuScreen({super.key, required this.order});

  final CafeOrder order;

  @override
  State<CafeMenuScreen> createState() => _CafeMenuScreenState();
}

class _CafeMenuScreenState extends State<CafeMenuScreen> {
  final CafeRepository _repository = CafeRepository();

  List<MenuCategory> _categories = const [];
  List<MenuItem> _allItems = const [];
  String? _categoryId;
  bool _loading = true;

  CafeKioskLayout get _layout => widget.order.layout;

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    final menu = await _repository.loadMenu();
    if (!mounted) return;
    setState(() {
      _categories = menu.categories;
      _allItems = menu.items;
      _categoryId = menu.categories.isNotEmpty ? menu.categories.first.id : null;
      _loading = false;
    });
  }

  Future<void> _pick(MenuItem item) async {
    final added = await showCafeOptionSheet(
      context,
      item,
      theme: _layout.themed(Theme.of(context)),
    );
    if (added != null) setState(() => widget.order.cart.add(added));
  }

  @override
  Widget build(BuildContext context) {
    return CafeKioskTheme(layout: _layout, child: _buildScreen(context));
  }

  Widget _buildScreen(BuildContext context) {
    final order = widget.order;
    if (_loading) {
      return KioskScaffold(
        title: '메뉴 고르기',
        guide: '메뉴를 불러오고 있어요.',
        step: 2,
        totalSteps: CafeDiningScreen.totalSteps,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final items =
        _allItems.where((m) => m.categoryId == _categoryId).toList();
    final side = _layout.categoryNav == CategoryNav.side;
    final menu = _MenuArea(
      items: items,
      style: _layout.menuStyle,
      narrow: side,
      onPick: _pick,
    );
    final categories = _CategoryBar(
      categories: _categories,
      selectedId: _categoryId,
      vertical: side,
      onSelect: (id) => setState(() => _categoryId = id),
    );
    return KioskScaffold(
      title: '메뉴 고르기',
      guide: '드실 메뉴를 눌러 주세요.',
      step: 2,
      totalSteps: CafeDiningScreen.totalSteps,
      showMic: true,
      body: side
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                categories,
                const VerticalDivider(width: 1),
                Expanded(child: menu),
              ],
            )
          : Column(
              children: [
                categories,
                Expanded(child: menu),
              ],
            ),
      bottom: _CartBar(
        count: order.totalCount,
        total: order.totalPrice,
        onTap: order.cart.isEmpty
            ? null
            : () async {
                await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => CafeCartScreen(order: order),
                ));
                setState(() {}); // 장바구니에서 바뀐 내용 반영
              },
      ),
    );
  }
}

/// 분류 버튼 줄. 위에 가로로 놓이거나([vertical] false) 왼쪽에 세로로 놓인다.
class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.categories,
    required this.selectedId,
    required this.vertical,
    required this.onSelect,
  });

  final List<MenuCategory> categories;
  final String? selectedId;
  final bool vertical;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    Widget button(MenuCategory c) {
      final selected = c.id == selectedId;
      return Material(
        color: selected ? primary : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onSelect(c.id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            alignment: Alignment.center,
            // 세로 줄은 가로가 좁으므로 여백을 줄여 '디저트'가 한 줄에 들어가게 한다.
            padding: EdgeInsets.symmetric(
                horizontal: vertical ? 6 : 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: primary, width: 2),
            ),
            child: Text(
              c.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : primary,
              ),
            ),
          ),
        ),
      );
    }

    if (vertical) {
      return SizedBox(
        width: 132,
        child: ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => button(categories[i]),
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.pagePadding, vertical: 10),
      child: Row(
        children: [
          for (final c in categories)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: button(c),
            ),
        ],
      ),
    );
  }
}

/// 메뉴 영역. 격자(카드) 또는 목록(줄)으로 보여 준다.
class _MenuArea extends StatelessWidget {
  const _MenuArea({
    required this.items,
    required this.style,
    required this.narrow,
    required this.onPick,
  });

  final List<MenuItem> items;
  final MenuDisplay style;

  /// 왼쪽에 분류 줄이 있어 가로가 좁은 경우.
  final bool narrow;
  final ValueChanged<MenuItem> onPick;

  @override
  Widget build(BuildContext context) {
    final padding = EdgeInsets.all(narrow ? 12 : AppTheme.pagePadding);
    if (style == MenuDisplay.list) {
      return ListView.separated(
        padding: padding,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _MenuRow(
          item: items[i],
          onTap: items[i].soldOut ? null : () => onPick(items[i]),
        ),
      );
    }
    // 좁을 때는 한 칸을 줄여 카드 글씨가 작아지지 않게 한다(폰: 2칸 → 1칸).
    final columns = context.gridColumns() - (narrow ? 1 : 0);
    return GridView.count(
      padding: padding,
      crossAxisCount: columns,
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      childAspectRatio: columns == 1 ? 1.5 : 0.82,
      children: [
        for (final m in items)
          _MenuCard(item: m, onTap: m.soldOut ? null : () => onPick(m)),
      ],
    );
  }
}

class _PopularBadge extends StatelessWidget {
  const _PopularBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.accent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text('인기',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }
}

/// 격자용 메뉴 카드.
class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.item, required this.onTap});

  final MenuItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: item.soldOut ? Colors.grey.shade200 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: item.soldOut ? Colors.grey : theme.colorScheme.primary,
            width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(item.emoji, style: const TextStyle(fontSize: 56)),
                      const SizedBox(height: 8),
                      Text(item.name,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(item.soldOut ? '품절' : won(item.price),
                          style: theme.textTheme.bodyLarge?.copyWith(
                              color: item.soldOut ? Colors.red : null)),
                    ],
                  ),
                ),
              ),
            ),
            if (item.isPopular && !item.soldOut)
              const Positioned(top: 8, left: 8, child: _PopularBadge()),
          ],
        ),
      ),
    );
  }
}

/// 목록용 메뉴 한 줄.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.item, required this.onTap});

  final MenuItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: item.soldOut ? Colors.grey.shade200 : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: item.soldOut ? Colors.grey : theme.colorScheme.primary,
                width: 2),
          ),
          child: Row(
            children: [
              Text(item.emoji, style: const TextStyle(fontSize: 40)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.isPopular && !item.soldOut) ...[
                      const _PopularBadge(),
                      const SizedBox(height: 4),
                    ],
                    Text(item.name, style: theme.textTheme.titleLarge),
                    Text(item.soldOut ? '품절' : won(item.price),
                        style: theme.textTheme.bodyLarge?.copyWith(
                            color: item.soldOut ? Colors.red : null)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({required this.count, required this.total, this.onTap});

  final int count;
  final int total;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.shopping_cart, size: 30),
      label: Text(count == 0 ? '메뉴를 골라 주세요' : '$count개 · ${won(total)} 주문하기'),
    );
  }
}
