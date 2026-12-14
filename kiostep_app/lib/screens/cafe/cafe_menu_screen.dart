import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../core/format.dart';
import '../../core/responsive.dart';
import '../../core/voice_match.dart';
import '../../core/voice_service.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/cafe_models.dart';
import '../../data/cafe_repository.dart';
import '../../data/mission_tracker.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/practice_tone.dart';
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
    if (added == null) {
      // 메뉴를 눌렀다가 옵션 창을 닫으면 잘못 누른 메뉴를 취소한 것으로 센다.
      missionTracker.mistake('메뉴');
      return;
    }
    setState(() => widget.order.cart.add(added));
  }

  /// 말로 메뉴를 골랐는데 따뜻하게/차갑게를 아직 듣지 못한 메뉴와 수량.
  /// 다음에 "따뜻하게"나 "차갑게"라고 하면 이 메뉴를 담는다.
  MenuItem? _waitingItem;
  int _waitingQuantity = 1;

  static Temperature? _temperatureFromVoice(String heard) {
    if (VoiceMatch.hasAny(heard, ['차갑', '차가', '아이스', '시원', '찬'])) {
      return Temperature.iced;
    }
    if (VoiceMatch.hasAny(heard, ['따뜻', '뜨거', '뜨겁', '핫'])) {
      return Temperature.hot;
    }
    return null;
  }

  /// 말로 고른 메뉴를 옵션 창 없이 바로 담는다. 같은 메뉴·같은 온도가 있으면 수량만 늘린다.
  void _addByVoice(MenuItem item, Temperature? temperature, int quantity) {
    final cart = widget.order.cart;
    final same = cart.where(
      (c) => c.item.id == item.id && c.temperature == temperature,
    );
    setState(() {
      if (same.isEmpty) {
        cart.add(
          CartItem(item: item, temperature: temperature, quantity: quantity),
        );
      } else {
        same.first.quantity += quantity;
      }
      _categoryId = item.categoryId; // 담은 메뉴가 화면에 보이게 한다
      _waitingItem = null;
    });
    final option = temperature == null ? '' : '${temperature.label} ';
    _say('$option${item.name} $quantity개를 담았어요.');
  }

  void _say(String sentence) {
    if (AppSettingsScope.of(context).voiceGuideEnabled) {
      voice.speakTap(sentence);
    }
  }

  Future<void> _toCart() async {
    sayTap(context, '주문하기');
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CafeCartScreen(order: widget.order)),
    );
    if (mounted) setState(() {}); // 주문 확인에서 바뀐 내용 반영
  }

  /// 말로 주문하기. "차가운 아메리카노 두 잔", "커피"(분류), "주문할게요", "모두 지워".
  Future<bool> _onVoice(String heard) async {
    if (_loading) return false;
    final temperature = _temperatureFromVoice(heard);
    final quantity = VoiceMatch.quantity(heard);

    // 메뉴 이름. 다 팔린 메뉴는 고를 수 없다.
    final i = VoiceMatch.bestName(heard, [for (final m in _allItems) m.name]);
    if (i >= 0) {
      final item = _allItems[i];
      if (item.soldOut) {
        _say('${item.name}는 지금 다 팔렸어요. 다른 메뉴를 골라 주세요.');
        return true;
      }
      if (item.hasTemperature && temperature == null) {
        setState(() {
          _waitingItem = item;
          _waitingQuantity = quantity ?? 1;
          _categoryId = item.categoryId;
        });
        _say('${item.name}, 따뜻하게와 차갑게 중에 말해 주세요.');
        return true;
      }
      _addByVoice(
        item,
        item.hasTemperature ? temperature : null,
        quantity ?? 1,
      );
      return true;
    }

    // 앞에서 메뉴만 말했으면, 이번 말에서 따뜻하게/차갑게를 듣는다.
    final waiting = _waitingItem;
    if (waiting != null && temperature != null) {
      _addByVoice(waiting, temperature, quantity ?? _waitingQuantity);
      return true;
    }

    if (VoiceMatch.hasAny(heard, ['주문', '결제', '다골랐', '계산'])) {
      if (widget.order.cart.isEmpty) {
        _say('먼저 메뉴를 담아 주세요.');
      } else {
        await _toCart();
      }
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['모두지', '전부지', '전체삭제', '다지워', '비워'])) {
      if (widget.order.cart.isNotEmpty) await _clearCart();
      return true;
    }

    // 분류 이름(커피, 음료, 디저트…)
    final c = VoiceMatch.bestName(heard, [for (final c in _categories) c.name]);
    if (c >= 0) {
      sayTap(context, _categories[c].name);
      setState(() => _categoryId = _categories[c].id);
      return true;
    }
    return false;
  }

  /// 담은 메뉴 전체 삭제. 잘못 눌렀을 때를 위해 한 번 물어본다.
  Future<void> _clearCart() async {
    sayTap(context, '전체 삭제');
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ToneColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: cafeLayoutTone(context, _layout).border),
        ),
        title: const Text(
          '담은 메뉴를 모두 지울까요?',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: ToneColors.ink,
          ),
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
    if (yes == true && mounted) {
      // 담은 것을 지우면 실수로 센다.
      if (widget.order.cart.isNotEmpty) missionTracker.mistake('메뉴');
      setState(widget.order.cart.clear);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CafeKioskTheme(
      layout: _layout,
      child: Builder(builder: _buildScreen),
    );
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
        brandLogo: BrandLogo(brand: _layout.brand, size: 34),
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
      brandLogo: BrandLogo(brand: _layout.brand, size: 34),
      stepLabels: cafeStepLabels,
      showMic: true,
      onVoice: _onVoice,
      body: ColoredBox(
        color: cafePaper(context),
        child: side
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
      ),
      bottom: _CartTray(
        order: order,
        onChanged: () => setState(() {}),
        onClear: _clearCart,
        onOrder: order.cart.isEmpty ? null : _toCart,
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
    final tone = cafeTone(context);

    Widget tab(MenuCategory c) {
      final selected = c.id == selectedId;
      // 고른 분류는 매장 색으로 꽉 채우고, 나머지는 옅은 바탕에 얇은 테두리.
      return Material(
        color: selected ? primary : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: selected ? primary : tone.border, width: 1.3),
        ),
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
                color: selected ? Colors.white : ToneColors.ink,
              ),
            ),
          ),
        ),
      );
    }

    if (vertical) {
      return Container(
        width: 124,
        decoration: BoxDecoration(
          color: tone.fill,
          border: Border(right: BorderSide(color: tone.border)),
        ),
        child: ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => tab(categories[i]),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: tone.fill,
        border: Border(bottom: BorderSide(color: tone.border)),
      ),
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
        color: Color(0xFFC4473A),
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
        color: ToneColors.paper.withValues(alpha: 0.75),
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: ToneColors.mutedInk,
            borderRadius: BorderRadius.circular(999),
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
                    color: ToneColors.ink,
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
                          color: ToneColors.ink,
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
                  ToneDot(icon: Icons.add_rounded, color: primary, size: 36),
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
                    color: ToneColors.ink,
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
                          // 담은 수량을 줄이면 너무 많이 담은 것이라 실수로 센다.
                          missionTracker.mistake('메뉴');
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
                    missionTracker.mistake('메뉴');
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
          style: cafeFilledStyle(),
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
    final tone = cafeTone(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 2, 6),
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.border),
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
                    color: ToneColors.ink,
                  ),
                ),
                if (item.optionText.isNotEmpty)
                  Text(
                    item.optionText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      color: ToneColors.mutedInk,
                    ),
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
            color: ToneColors.mutedInk,
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
