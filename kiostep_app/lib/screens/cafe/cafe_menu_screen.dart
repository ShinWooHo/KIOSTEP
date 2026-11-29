import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/responsive.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/cafe_repository.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'cafe_cart_screen.dart';
import 'cafe_dining_screen.dart';
import 'cafe_menu_art.dart';
import 'cafe_option_sheet.dart';
import 'cafe_widgets.dart';

/// 카페 연습 2단계: 메뉴 고르기 (분류 + 메뉴 + 아래 주문 판).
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
    final menu = await _repository.loadMenu(_layout.brand.id);
    if (!mounted) return;
    setState(() {
      _categories = menu.categories;
      _allItems = menu.items;
      _categoryId = menu.categories.isNotEmpty
          ? menu.categories.first.id
          : null;
      _loading = false;
    });
  }

  Future<void> _pick(MenuItem item) async {
    sayTap(context, item.name);
    final added = await showCafeOptionSheet(
      context,
      item,
      theme: _layout.themed(Theme.of(context)),
    );
    if (added != null) setState(() => widget.order.cart.add(added));
  }

  /// 담은 메뉴 전체 삭제. 잘못 눌렀을 때를 위해 한 번 물어본다.
  Future<void> _clearCart() async {
    sayTap(context, '전체 삭제');
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          '담은 메뉴를 모두 지울까요?',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('아니요', style: TextStyle(fontSize: 20)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('모두 지우기', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
    if (yes == true && mounted) setState(widget.order.cart.clear);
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
        brand: _layout.storeName,
        stepLabels: cafeStepLabels,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final items = _allItems.where((m) => m.categoryId == _categoryId).toList();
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
      onSelect: (id) {
        sayTap(context, _categories.firstWhere((c) => c.id == id).name);
        setState(() => _categoryId = id);
      },
    );
    return KioskScaffold(
      title: '메뉴 고르기',
      guide: '드실 메뉴를 눌러 주세요.',
      step: 2,
      totalSteps: CafeDiningScreen.totalSteps,
      brand: _layout.storeName,
      stepLabels: cafeStepLabels,
      showMic: true,
      body: side
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                categories,
                Expanded(child: menu),
              ],
            )
          : Column(
              children: [
                categories,
                Expanded(child: menu),
              ],
            ),
      bottom: _CartTray(
        order: order,
        onChanged: () => setState(() {}),
        onClear: _clearCart,
        onOrder: order.cart.isEmpty
            ? null
            : () async {
                sayTap(context, '주문하기');
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CafeCartScreen(order: order),
                  ),
                );
                setState(() {}); // 주문 확인에서 바뀐 내용 반영
              },
      ),
    );
  }
}

/// 분류 탭. 위에 가로로 놓이거나([vertical] false) 왼쪽에 세로로 놓인다.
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

    Widget tab(MenuCategory c) {
      final selected = c.id == selectedId;
      return Material(
        color: selected ? primary : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () => onSelect(c.id),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56, minWidth: 76),
            alignment: Alignment.center,
            // 세로 줄은 가로가 좁으므로 여백을 줄여 '디저트'가 한 줄에 들어가게 한다.
            padding: EdgeInsets.symmetric(
              horizontal: vertical ? 6 : 18,
              vertical: 10,
            ),
            child: Text(
              c.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : Colors.black87,
              ),
            ),
          ),
        ),
      );
    }

    if (vertical) {
      return Container(
        width: 124,
        color: Colors.white,
        child: ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => tab(categories[i]),
        ),
      );
    }
    return Container(
      color: Colors.white,
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            for (final c in categories)
              Padding(padding: const EdgeInsets.only(right: 10), child: tab(c)),
          ],
        ),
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
    final padding = EdgeInsets.all(narrow ? 12 : 16);
    // 좁을 때는 한 칸을 줄여 카드 글씨가 작아지지 않게 한다(폰: 2칸 → 1칸).
    final columns = context.gridColumns() - (narrow ? 1 : 0);
    // 한 칸짜리 격자는 목록과 같으므로 줄 모양으로 그린다.
    if (style == MenuDisplay.list || columns <= 1) {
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
    return GridView.count(
      padding: padding,
      crossAxisCount: columns,
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      childAspectRatio: 0.8,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: const BoxDecoration(
        color: Color(0xFFD93025),
        borderRadius: BorderRadius.only(bottomRight: Radius.circular(12)),
      ),
      child: const Text(
        '인기',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// 품절 메뉴 위를 덮는 표시.
class _SoldOutCover extends StatelessWidget {
  const _SoldOutCover({this.alignment = Alignment.center});

  /// '품절' 표시가 놓일 자리. 목록에서는 메뉴 이름을 가리지 않게 오른쪽에 둔다.
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.white.withValues(alpha: 0.72),
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            '품절',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// 격자용 메뉴 카드: 사진 자리, 이름, 값.
class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.item, required this.onTap});

  final MenuItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return KioskPanel(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MenuPhoto(item: item, size: 112),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  won(item.price),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),
              ],
            ),
          ),
          if (item.isPopular && !item.soldOut)
            const Positioned(top: 0, left: 0, child: _PopularBadge()),
          if (item.soldOut) const _SoldOutCover(),
        ],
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
    final primary = Theme.of(context).colorScheme.primary;
    return KioskPanel(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 92),
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              children: [
                MenuPhoto(item: item, size: 72),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        won(item.price),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!item.soldOut)
                  Icon(Icons.add_circle, color: primary, size: 36),
              ],
            ),
          ),
          if (item.isPopular && !item.soldOut)
            const Positioned(top: 0, left: 0, child: _PopularBadge()),
          if (item.soldOut)
            const _SoldOutCover(alignment: Alignment.centerRight),
        ],
      ),
    );
  }
}

/// 화면 아래 주문 판: 담은 메뉴 줄 + 주문하기 버튼.
class _CartTray extends StatelessWidget {
  const _CartTray({
    required this.order,
    required this.onChanged,
    required this.onClear,
    required this.onOrder,
  });

  final CafeOrder order;

  /// 수량을 바꾸거나 메뉴를 뺀 뒤 화면을 다시 그리게 한다.
  final VoidCallback onChanged;
  final VoidCallback onClear;
  final VoidCallback? onOrder;

  @override
  Widget build(BuildContext context) {
    final count = order.totalCount;
    // 글씨 크기 설정에 맞춰 담은 메뉴 줄의 높이를 잡는다.
    final rowHeight = MediaQuery.textScalerOf(context).scale(46) + 30;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (order.cart.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  '담은 메뉴 $count개',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.delete_outline, size: 24),
                label: const Text('전체 삭제', style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
          SizedBox(
            height: rowHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: order.cart.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final c = order.cart[i];
                return _TrayItem(
                  item: c,
                  onMinus: c.quantity > 1
                      ? () {
                          c.quantity--;
                          onChanged();
                        }
                      : null,
                  onPlus: c.quantity < 9
                      ? () {
                          c.quantity++;
                          onChanged();
                        }
                      : null,
                  onRemove: () {
                    sayTap(context, '${c.item.name} 빼기');
                    order.cart.remove(c);
                    onChanged();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        ElevatedButton.icon(
          onPressed: onOrder,
          icon: const Icon(Icons.shopping_cart, size: 30),
          label: Text(
            count == 0
                ? '메뉴를 골라 주세요'
                : '$count개 · ${won(order.totalPrice)} 주문하기',
          ),
        ),
      ],
    );
  }
}

/// 주문 판 안의 담은 메뉴 하나.
class _TrayItem extends StatelessWidget {
  const _TrayItem({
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
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 2, 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  item.item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (item.optionText.isNotEmpty)
                  Text(
                    item.optionText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, color: Colors.black54),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          QtyStepper(
            quantity: item.quantity,
            buttonSize: 40,
            onMinus: onMinus,
            onPlus: onPlus,
          ),
          IconButton(
            tooltip: '빼기',
            iconSize: 26,
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
