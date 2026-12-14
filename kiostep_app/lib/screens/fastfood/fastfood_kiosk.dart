import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/responsive.dart';
import '../../core/voice_match.dart';
import '../../data/extra_missions.dart';
import '../../data/fastfood_kiosk_layout.dart';
import '../../data/mission_models.dart';
import '../../data/mission_tracker.dart';
import '../../data/models.dart';
import '../../widgets/pay_icon.dart';
import '../../widgets/pay_terminal_dialog.dart';
import '../../widgets/practice_tone.dart';
import '../../widgets/step_kiosk.dart';
import 'fastfood_photo.dart';

/// 패스트푸드 키오스크 연습(버거킹·맥도날드·롯데리아).
///
/// 카페와 다른 점은 '세트'다. 버거를 고르면 단품인지 세트인지 묻고, 세트면 사이드와 음료를
/// 바꿀 수 있으며, 실제 키오스크처럼 "라지 세트로 키울까요?" 하고 한 번 더 권한다.
/// 권하는 대로 누르면 값이 오르므로, 필요 없으면 "아니요"를 누르는 것도 연습이다.
///
/// 매장마다 키오스크 생김새가 다르듯, 열 때마다 화면 배치([FastfoodKioskLayout])가 바뀐다.
/// 연습과 미션 모두 그렇다.
class FastfoodKiosk extends StatefulWidget {
  const FastfoodKiosk({super.key});

  @override
  State<FastfoodKiosk> createState() => _FastfoodKioskState();
}

class _FastfoodKioskState extends State<FastfoodKiosk> with StepKiosk {
  static const _labels = ['가게', '방법', '메뉴', '확인', '결제'];

  /// 메뉴 화면의 분류.
  static const _tabs = ['버거', '사이드', '음료'];

  /// 왼쪽에 세로로 놓이는 분류 줄의 너비.
  static const double _sideWidth = 96;

  /// 이번 주문의 화면 배치. 열 때 한 번 뽑아 끝까지 쓴다.
  final FastfoodKioskLayout _layout = FastfoodKioskLayout.next();

  FastfoodOrder? _order;
  int _tab = 0;
  bool _paying = false;
  MissionGrade? _grade;

  @override
  void initState() {
    super.initState();
    // 미션은 가게가 정해져 있어 가게 고르기를 건너뛴다(가게마다 메뉴가 다르다).
    final brand = FastfoodBrand.byId(currentMission.value?.fastfoodGoal?.brand);
    if (brand != null) {
      _order = FastfoodOrder(brand);
      step = 1;
    }
  }

  FastfoodBrand get _brand => _order?.brand ?? FastfoodBrand.burgerking;

  /// 가게 고유색. 가게를 고르기 전에는 버거킹 색과 같은 갈색이다.
  Color get _color => _brand.color;

  /// 가게 색을 옅게 푼 카드 바탕·테두리(연습 방식 화면과 같은 느낌).
  ToneColors get _tone => PracticePalette.of(context).brand(_color);

  /// 아래 큰 단추: 그림자 없이 둥글게. 색은 [frame]이 가게 색으로 정한다.
  ButtonStyle get _bottomStyle => ElevatedButton.styleFrom(
    elevation: 0,
    shadowColor: Colors.transparent,
    disabledBackgroundColor: _tone.fill,
    disabledForegroundColor: ToneColors.mutedInk,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: _tone.border),
    ),
  );

  void _pickBrand(FastfoodBrand brand) {
    say('${brand.name}을 선택했어요.');
    _order = FastfoodOrder(brand);
    goTo(1);
  }

  void _pickDining(bool takeOut) {
    say(takeOut ? '포장을 선택했어요.' : '매장에서 식사를 선택했어요.');
    _order!.takeOut = takeOut;
    goTo(2);
  }

  /// 담는다. 같은 것이 이미 있으면 수량만 늘린다.
  void _add(FastfoodLine line) {
    final cart = _order!.cart;
    final same = cart.where(
      (l) =>
          l.burger.id == line.burger.id &&
          l.set == line.set &&
          l.large == line.large &&
          l.side?.id == line.side?.id &&
          l.drink?.id == line.drink?.id,
    );
    setState(() {
      if (same.isEmpty) {
        cart.add(line);
      } else {
        same.first.quantity += line.quantity;
      }
    });
    say('${line.title}${line.detail.isEmpty ? '' : ', ${line.detail}'}를 담았어요.');
  }

  /// 버거를 누르면: 단품/세트 → (세트면) 사이드·음료 → 라지로 키울지 묻고 담는다.
  Future<void> _pickBurger(FoodItem burger) async {
    say(burger.name);
    final set = await showDialog<bool>(
      context: context,
      builder: (_) => _SetOrSingleDialog(burger: burger, color: _brand.color),
    );
    if (!mounted) return;
    if (set == null) {
      // 버거를 눌렀다가 취소하면 잘못 누른 메뉴를 취소한 것으로 센다.
      countMistake('메뉴');
      return;
    }
    if (!set) {
      _add(FastfoodLine(burger: burger));
      return;
    }
    say('세트를 선택했어요. 사이드와 음료를 확인해 주세요.');
    final picked = await showDialog<(FoodItem, FoodItem)>(
      context: context,
      builder: (_) => _SetOptionsDialog(burger: burger, color: _brand.color),
    );
    if (!mounted) return;
    if (picked == null) {
      countMistake('메뉴');
      return;
    }
    // 실제 키오스크처럼 한 번 더 권한다. 누르면 값이 오른다.
    say('라지 세트로 바꾸시겠어요?');
    final large = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: ToneColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: _dialogShape(context, _color),
        title: const Text(
          '라지 세트로 바꾸시겠어요?',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: ToneColors.ink,
          ),
        ),
        content: Text(
          '감자튀김과 음료가 커져요.\n${won(fastfoodLargeExtra)}이 더 붙어요.',
          style: const TextStyle(
            fontSize: 20,
            height: 1.4,
            color: ToneColors.mutedInk,
          ),
        ),
        actions: [
          TextButton(
            style: _dialogButton(_color),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('아니요, 그대로', style: TextStyle(fontSize: 20)),
          ),
          TextButton(
            style: _dialogButton(_color),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('네, 크게', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
    if (large == null || !mounted) return;
    _add(FastfoodLine(
      burger: burger,
      set: true,
      large: large,
      side: picked.$1,
      drink: picked.$2,
    ));
  }

  /// 결제 수단을 고르면 결제기 창이 뜬다. 카드는 꽂았다 뽑고, 휴대폰은 대고,
  /// 쿠폰은 바코드를 비춰야 주문이 끝난다. 창에서 "결제 취소"를 누르면 수단을 다시 고른다.
  /// 결제기 창은 눌러서만 쓸 수 있어, 말로 골랐을 때([byVoice])는 동작이 저절로 이어진다.
  Future<void> _pay(PayMethod method, {bool byVoice = false}) async {
    if (_paying) return;
    _paying = true;
    // 미션 중이면 결제 수단을 누른 순간까지를 걸린 시간으로 본다.
    final mission = currentMission.value;
    final elapsedSec = missionElapsedSec;
    final paid = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PayTerminalDialog<bool>(
        method: method,
        amount: _order!.totalPrice,
        color: _color,
        auto: byVoice,
        work: () async => true,
      ),
    );
    _paying = false;
    if (paid != true || !mounted) return;
    _order!.pay = method;
    final grade = mission == null
        ? null
        : gradeFastfoodMission(mission, _order!, elapsedSec);
    setState(() {
      _grade = grade;
      finished = true;
    });
    say('결제가 끝났어요. 주문 번호를 확인해 주세요.');
  }

  // ───────────── 말로 하기 ─────────────

  Future<bool> _onVoice(String heard) async {
    switch (step) {
      case 0:
        const spoken = {
          'burgerking': ['버거킹', '와퍼'],
          'mcdonalds': ['맥도날드', '맥날', '맥도'],
          'lotteria': ['롯데리아', '롯리'],
        };
        for (final b in FastfoodBrand.all) {
          if (VoiceMatch.hasAny(heard, spoken[b.id]!)) {
            _pickBrand(b);
            return true;
          }
        }
        return false;
      case 1:
        if (VoiceMatch.hasAny(heard, ['포장', '가져', '가지고', '테이크'])) {
          _pickDining(true);
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['매장', '먹고', '먹을', '여기', '식사'])) {
          _pickDining(false);
          return true;
        }
        return false;
      case 2:
        return _menuVoice(heard);
      case 3:
        if (VoiceMatch.hasAny(heard, ['추가', '더담', '더고', '메뉴'])) {
          goTo(2);
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['결제', '계산', '맞아', '확인', '주문'])) {
          goTo(4);
          return true;
        }
        return false;
      default:
        if (finished) {
          if (VoiceMatch.hasAny(heard, ['확인', '끝', '받았'])) {
            leave();
            return true;
          }
          return false;
        }
        // "카드로 할게요", "휴대폰 결제", "쿠폰 쓸게요"
        final method = PayMethod.fromVoice(heard);
        if (method == null) return false;
        await _pay(method, byVoice: true);
        return true;
    }
  }

  /// "빅맥 세트 사이다로", "와퍼 단품", "주문할게요"
  Future<bool> _menuVoice(String heard) async {
    final burgers = _brand.burgers;
    final i = VoiceMatch.bestName(heard, [for (final b in burgers) b.name]);
    if (i >= 0) {
      final burger = burgers[i];
      final set = VoiceMatch.hasAny(heard, ['세트']);
      if (!set && !VoiceMatch.hasAny(heard, ['단품', '버거만', '하나만'])) {
        // 단품인지 세트인지 말하지 않았으면 눌렀을 때처럼 묻는다.
        await _pickBurger(burger);
        return true;
      }
      if (!set) {
        _add(FastfoodLine(burger: burger));
        return true;
      }
      // 말로 고른 세트는 권하는 창 없이 보통 크기로 담는다. 사이드·음료는 말한 것으로 바꾼다.
      final s = VoiceMatch.bestName(heard, [for (final x in fastfoodSides) x.name]);
      final d = VoiceMatch.bestName(heard, [for (final x in fastfoodDrinks) x.name]);
      _add(FastfoodLine(
        burger: burger,
        set: true,
        side: fastfoodSides[s < 0 ? 0 : s],
        drink: fastfoodDrinks[d < 0 ? 0 : d],
      ));
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['주문', '결제', '다골랐', '계산'])) {
      if (_order!.cart.isEmpty) {
        say('먼저 메뉴를 담아 주세요.');
      } else {
        goTo(3);
      }
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['모두지', '전부지', '다지워', '비워'])) {
      // 담은 것을 지우면 메뉴를 잘못 고른 것으로 센다.
      if (_order!.cart.isNotEmpty) countMistake('메뉴');
      setState(_order!.cart.clear);
      say('담은 메뉴를 모두 지웠어요.');
      return true;
    }
    final t = VoiceMatch.bestName(heard, _tabs);
    if (t >= 0) {
      setState(() => _tab = t);
      say(_tabs[t]);
      return true;
    }
    return false;
  }

  // ───────────── 화면 ─────────────

  @override
  Widget build(BuildContext context) {
    final brand = _brand;
    final (guide, body, bottom) = finished ? _doneStep() : _stepView();
    return frame(
      brand: _order == null ? '패스트푸드' : brand.name,
      icon: Icons.fastfood,
      color: _order == null ? const Color(0xFF8A2B0E) : brand.color,
      onColor: _order == null ? Colors.white : brand.onColor,
      labels: _labels,
      guide: guide,
      // 회색 바탕 대신 따뜻한 종이색.
      body: ColoredBox(color: ToneColors.paper, child: body),
      bottom: bottom,
      onVoice: _onVoice,
    );
  }

  (String, Widget, Widget?) _stepView() => switch (step) {
    0 => ('어느 가게에서 주문해 볼까요?', _brandBody(), null),
    1 => ('매장에서 드시나요, 포장하시나요?', _diningBody(), null),
    2 => (
      '드실 메뉴를 눌러 주세요. 버거는 단품과 세트 중에 골라요.',
      _menuBody(),
      _cartTray(),
    ),
    3 => (
      '주문하신 내용이 맞는지 확인해 주세요.',
      _confirmBody(),
      ElevatedButton(
        style: _bottomStyle,
        onPressed: _order!.cart.isEmpty ? null : () => goTo(4),
        child: Text('${won(_order!.totalPrice)} 결제하기'),
      ),
    ),
    _ => (
      '${won(_order!.totalPrice)}을 어떻게 내시겠어요?',
      _payBody(),
      null,
    ),
  };

  Widget _brandBody() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final b in FastfoodBrand.all) ...[
          Material(
            color: b.color,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: PracticePalette.of(context).brand(b.color).border,
                width: 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _pickBrand(b),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Row(
                  children: [
                    FoodPhoto(
                      brand: b,
                      item: b.burgers.first,
                      size: 72,
                      background: Colors.transparent,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            b.name,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: b.onColor,
                            ),
                          ),
                          Text(
                            [for (final x in b.burgers.take(3)) x.name].join(' · '),
                            style: TextStyle(
                              fontSize: 17,
                              color: b.onColor.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 연습 방식 카드처럼 동그란 화살표 단추.
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: b.onColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 26,
                        color: b.color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _diningBody() {
    Widget tile(String emoji, String label, bool takeOut) => Expanded(
      child: KioskCard(
        onTap: () => _pickDining(takeOut),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 그림은 가게 색을 옅게 푼 동그라미 안에.
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _tone.fill,
                shape: BoxShape.circle,
                border: Border.all(color: _tone.border),
              ),
              child: Text(
                emoji,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 52),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _color,
              ),
            ),
          ],
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          '식사 방법을 선택해 주세요',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: ToneColors.ink,
          ),
        ),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 매장마다 순서가 다르다. 글을 읽고 골라야 한다.
              if (_layout.takeOutFirst) ...[
                tile('🛍️', '포장', true),
                const SizedBox(width: 14),
                tile('🍽️', '매장에서\n식사', false),
              ] else ...[
                tile('🍽️', '매장에서\n식사', false),
                const SizedBox(width: 14),
                tile('🛍️', '포장', true),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _menuBody() {
    final items = switch (_tab) {
      0 => _brand.burgers,
      1 => fastfoodSides,
      _ => fastfoodDrinks,
    };
    final side = _layout.categoryNav == CategoryNav.side;
    final menu = _menuArea(items, narrow: side);
    return side
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _tabBar(vertical: true),
              Expanded(child: menu),
            ],
          )
        : Column(
            children: [
              _tabBar(vertical: false),
              Expanded(child: menu),
            ],
          );
  }

  /// 분류(버거·사이드·음료) 단추 하나.
  Widget _tabButton(int i, {required double height}) {
    final on = i == _tab;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: Size(0, height),
        padding: EdgeInsets.zero,
        // 고른 분류는 가게 색, 나머지는 옅은 바탕에 얇은 테두리.
        backgroundColor: on ? _color : _tone.fill,
        foregroundColor: on ? _brand.onColor : _color,
        side: BorderSide(color: on ? _color : _tone.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      onPressed: () {
        say(_tabs[i]);
        setState(() => _tab = i);
      },
      // 글씨를 아주 크게 해도 좁은 세로 줄에서 두 줄로 꺾이지 않게 한다.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(_tabs[i], maxLines: 1, softWrap: false),
      ),
    );
  }

  /// 분류 줄. 위에 가로로 놓이거나([vertical] false) 왼쪽에 세로로 놓인다.
  Widget _tabBar({required bool vertical}) {
    if (vertical) {
      return Container(
        width: _sideWidth,
        decoration: BoxDecoration(
          color: ToneColors.paper,
          border: Border(right: BorderSide(color: _tone.border)),
        ),
        child: ListView.separated(
          padding: const EdgeInsets.all(6),
          itemCount: _tabs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _tabButton(i, height: 64),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: ToneColors.paper,
        border: Border(bottom: BorderSide(color: _tone.border)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: _tabButton(i, height: 52)),
          ],
        ],
      ),
    );
  }

  void _pickItem(FoodItem item) {
    if (_tab == 0) {
      _pickBurger(item);
    } else {
      // 사이드·음료는 따로 하나씩 담는다(세트에 든 것과는 별개).
      _add(FastfoodLine(burger: item));
    }
  }

  /// 메뉴 값. 버거는 단품과 세트 값을 함께 보여 준다. 좁은 칸에서는 두 줄로 나눈다.
  String _priceText(FoodItem item, {required bool twoLines}) => _tab == 0
      ? '단품 ${won(item.price)}${twoLines ? '\n' : ' · '}세트 ${won(item.price + fastfoodSetExtra)}'
      : won(item.price);

  /// 메뉴 영역. 목록(줄) 또는 사진 카드(격자)로 보여 준다.
  /// [narrow]는 왼쪽에 분류 줄이 있어 가로가 좁은 경우다.
  Widget _menuArea(List<FoodItem> items, {required bool narrow}) {
    final padding = EdgeInsets.all(narrow ? 10 : 14);
    if (_layout.menuStyle == MenuDisplay.list) {
      return ListView.separated(
        padding: padding,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _menuRow(items[i], narrow: narrow),
      );
    }
    // 좁을 때는 한 칸을 줄여 카드 글씨가 작아지지 않게 한다(폰: 2칸 → 1칸).
    final columns = context.gridColumns() - (narrow ? 1 : 0);
    final rowCount = (items.length / columns).ceil();
    return ListView.separated(
      padding: padding,
      itemCount: rowCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      // 이름이 긴 메뉴가 있는 줄만 키가 커지게 줄마다 높이를 맞춘다.
      itemBuilder: (_, r) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var c = 0; c < columns; c++) ...[
              if (c > 0) const SizedBox(width: 12),
              Expanded(
                child: r * columns + c < items.length
                    ? _menuCard(items[r * columns + c], big: columns == 1)
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 목록용 메뉴 한 줄: 왼쪽 사진, 오른쪽 이름과 값.
  Widget _menuRow(FoodItem item, {required bool narrow}) {
    return KioskCard(
      onTap: () => _pickItem(item),
      padding: EdgeInsets.all(narrow ? 12 : 16),
      child: Row(
        children: [
          FoodPhoto(brand: _brand, item: item, size: narrow ? 64 : 76),
          SizedBox(width: narrow ? 12 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: ToneColors.ink,
                  ),
                ),
                Text(
                  _priceText(item, twoLines: narrow),
                  style: const TextStyle(
                    fontSize: 18,
                    color: ToneColors.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          // 좁을 때는 이름 자리를 넓히려고 담기 표시를 뺀다(줄 전체가 버튼이다).
          if (!narrow) Icon(Icons.add_circle, size: 40, color: _color),
        ],
      ),
    );
  }

  /// 격자용 메뉴 카드: 위에 사진, 아래에 이름과 값. [big]은 한 줄에 하나만 놓일 때다.
  Widget _menuCard(FoodItem item, {required bool big}) {
    return KioskCard(
      onTap: () => _pickItem(item),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      child: Column(
        children: [
          FoodPhoto(brand: _brand, item: item, size: big ? 104 : 88),
          const SizedBox(height: 8),
          Text(
            item.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              height: 1.2,
              color: ToneColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _priceText(item, twoLines: true),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, color: ToneColors.mutedInk),
          ),
        ],
      ),
    );
  }

  /// 아래 주문 판: 담은 개수·값과 주문하기.
  Widget _cartTray() {
    final order = _order!;
    return ElevatedButton(
      style: _bottomStyle,
      onPressed: order.cart.isEmpty
          ? null
          : () {
              say('주문하기');
              goTo(3);
            },
      child: Text(
        order.cart.isEmpty
            ? '메뉴를 담아 주세요'
            : '${order.totalCount}개 · ${won(order.totalPrice)} 주문하기',
      ),
    );
  }

  Widget _confirmBody() {
    final order = _order!;
    final primary = _color;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 식사 방법은 옅은 이름표로.
        Align(
          alignment: Alignment.centerLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _tone.fill,
              border: Border.all(color: _tone.border),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Text(
                order.takeOut == true ? '🛍️ 포장' : '🍽️ 매장에서 식사',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (final l in order.cart) ...[
          KioskCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l.title} ${l.quantity}개',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: ToneColors.ink,
                        ),
                      ),
                      if (l.detail.isNotEmpty)
                        Text(
                          l.detail,
                          style: const TextStyle(
                            fontSize: 18,
                            color: ToneColors.mutedInk,
                          ),
                        ),
                      Text(
                        won(l.total),
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '${l.title} 빼기',
                  iconSize: 32,
                  // 지우기 단추도 옅은 동그라미로.
                  style: IconButton.styleFrom(
                    backgroundColor: _tone.fill,
                    foregroundColor: primary,
                    side: BorderSide(color: _tone.border),
                  ),
                  onPressed: () {
                    say('${l.title}를 뺐어요.');
                    // 담은 것을 빼면 메뉴를 잘못 고른 것으로 센다.
                    countMistake('메뉴');
                    setState(() => order.cart.remove(l));
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (order.cart.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              '담은 메뉴가 없어요.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, color: ToneColors.mutedInk),
            ),
          ),
        OutlinedButton(
          onPressed: () {
            say('메뉴를 더 고를게요.');
            goTo(2);
          },
          child: const Text('메뉴 더 고르기'),
        ),
      ],
    );
  }

  Widget _payBody() {
    final primary = _color;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 결제 금액: 가게 색을 옅게 푼 카드에 금액만 가게 색으로 크게.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: _tone.fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _tone.border, width: 1.5),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  '결제 금액',
                  style: TextStyle(fontSize: 22, color: ToneColors.mutedInk),
                ),
              ),
              Text(
                won(_order!.totalPrice),
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          '결제 수단을 선택해 주세요',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: ToneColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        for (final m in PayMethod.values) ...[
          KioskCard(
            onTap: () => _pay(m),
            child: Row(
              children: [
                ToneDot(icon: payIcon(m), color: primary, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.label,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: ToneColors.ink,
                        ),
                      ),
                      Text(
                        m.subtitle,
                        style: const TextStyle(
                          fontSize: 18,
                          color: ToneColors.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ToneDot(icon: Icons.arrow_forward_rounded, color: primary),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  (String, Widget, Widget?) _doneStep() {
    final order = _order!;
    final primary = _color;
    final rule = Divider(height: 24, color: _tone.border);
    return (
      '주문이 끝났어요. 번호가 화면에 뜨면 받아 가세요.',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MissionOutcome(
            grade: _grade,
            answer: order.answerFor(currentMission.value?.fastfoodGoal),
            okText: '미션대로 주문했어요.',
            failText: '미션과 다르게 주문했어요.',
          ),
          // 영수증: 종이색 카드에 얇은 테두리.
          ToneCard(
            tone: _tone,
            fill: ToneColors.paper,
            child: Column(
              children: [
                const Text(
                  '주문 번호',
                  style: TextStyle(fontSize: 20, color: ToneColors.mutedInk),
                ),
                Text(
                  '${300 + order.totalPrice % 97}',
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),
                rule,
                for (final l in order.cart)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l.title} ${l.quantity}개'
                            '${l.detail.isEmpty ? '' : '\n${l.detail}'}',
                            style: const TextStyle(
                              fontSize: 19,
                              color: ToneColors.ink,
                            ),
                          ),
                        ),
                        Text(
                          won(l.total),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: ToneColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                rule,
                Text(
                  '${order.takeOut == true ? '포장' : '매장에서 식사'} · '
                  '${(order.pay ?? PayMethod.card).short} ${won(order.totalPrice)}',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ElevatedButton(
        style: _bottomStyle,
        onPressed: leave,
        child: const Text('확인'),
      ),
    );
  }
}

/// 안내창 모양: 종이색 바탕, 둥근 모서리, 가게 색을 옅게 푼 얇은 테두리.
ShapeBorder _dialogShape(BuildContext context, Color color) => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(20),
  side: BorderSide(color: PracticePalette.of(context).brand(color).border),
);

/// 안내창 아래 글자 단추. [filled]면 가게 색으로 채운다.
ButtonStyle _dialogButton(Color color, {bool filled = false}) =>
    TextButton.styleFrom(
      foregroundColor: filled ? Colors.white : color,
      backgroundColor: filled ? color : null,
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

/// 버거를 눌렀을 때: 단품으로 살지 세트로 살지.
class _SetOrSingleDialog extends StatelessWidget {
  const _SetOrSingleDialog({required this.burger, required this.color});

  final FoodItem burger;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget choice(String title, String note, int price, bool set) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: PracticePalette.of(context).brand(color).fill,
          side: BorderSide(color: color, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: () => Navigator.of(context).pop(set),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.normal,
                      color: ToneColors.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              won(price),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: ToneColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
    return AlertDialog(
      scrollable: true,
      backgroundColor: ToneColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: _dialogShape(context, color),
      title: Text(
        burger.name,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: ToneColors.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '단품과 세트 중에 골라 주세요',
            style: TextStyle(fontSize: 20, color: ToneColors.mutedInk),
          ),
          choice('단품', '버거만', burger.price, false),
          choice('세트', '버거 + 사이드 + 음료', burger.price + fastfoodSetExtra, true),
        ],
      ),
      actions: [
        TextButton(
          style: _dialogButton(ToneColors.mutedInk),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소', style: TextStyle(fontSize: 20)),
        ),
      ],
    );
  }
}

/// 세트의 사이드와 음료 고르기. 처음에는 감자튀김과 콜라가 골라져 있다.
class _SetOptionsDialog extends StatefulWidget {
  const _SetOptionsDialog({required this.burger, required this.color});

  final FoodItem burger;
  final Color color;

  @override
  State<_SetOptionsDialog> createState() => _SetOptionsDialogState();
}

class _SetOptionsDialogState extends State<_SetOptionsDialog> {
  FoodItem _side = fastfoodSides.first;
  FoodItem _drink = fastfoodDrinks.first;

  /// 사이드·음료를 직접 골랐는지. 처음 정해진 것(감자튀김·콜라)을 바꾸는 것은 실수가 아니다.
  bool _sidePicked = false;
  bool _drinkPicked = false;

  void _pickSide(FoodItem item) {
    // 직접 고른 것을 다른 것으로 바꾸면 실수로 센다.
    if (_sidePicked && item.id != _side.id) missionTracker.mistake('메뉴');
    setState(() {
      _sidePicked = true;
      _side = item;
    });
  }

  void _pickDrink(FoodItem item) {
    if (_drinkPicked && item.id != _drink.id) missionTracker.mistake('메뉴');
    setState(() {
      _drinkPicked = true;
      _drink = item;
    });
  }

  Widget _group(String title, List<FoodItem> items, FoodItem picked, ValueChanged<FoodItem> onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: ToneColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in items)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  // 고른 것은 가게 색, 나머지는 옅은 바탕에 얇은 테두리.
                  backgroundColor: item.id == picked.id
                      ? widget.color
                      : PracticePalette.of(context).brand(widget.color).fill,
                  foregroundColor: item.id == picked.id ? Colors.white : widget.color,
                  side: BorderSide(
                    color: item.id == picked.id
                        ? widget.color
                        : PracticePalette.of(context)
                              .brand(widget.color)
                              .border,
                    width: 1.5,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                onPressed: () => onPick(item),
                child: Text(
                  item.extra == 0 ? item.name : '${item.name} +${won(item.extra)}',
                ),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.burger.price + fastfoodSetExtra + _side.extra + _drink.extra;
    return AlertDialog(
      scrollable: true,
      backgroundColor: ToneColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: _dialogShape(context, widget.color),
      title: Text(
        '${widget.burger.name} 세트',
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: ToneColors.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _group('사이드', fastfoodSides, _side, _pickSide),
          const SizedBox(height: 14),
          _group('음료', fastfoodDrinks, _drink, _pickDrink),
        ],
      ),
      actions: [
        TextButton(
          style: _dialogButton(ToneColors.mutedInk),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소', style: TextStyle(fontSize: 20)),
        ),
        TextButton(
          style: _dialogButton(widget.color, filled: true),
          onPressed: () => Navigator.of(context).pop((_side, _drink)),
          child: Text('${won(price)} 담기', style: const TextStyle(fontSize: 20)),
        ),
      ],
    );
  }
}
