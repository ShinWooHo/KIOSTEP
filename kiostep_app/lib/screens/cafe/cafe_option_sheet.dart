import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/cafe_models.dart';
import '../../data/mission_tracker.dart';
import 'cafe_menu_art.dart';
import 'cafe_widgets.dart';

/// 메뉴를 누르면 화면 가운데에 뜨는 옵션 창 (온도, 크기, 수량).
/// 담기를 누르면 [CartItem], 닫으면 null.
/// [theme]을 주면 창 안의 버튼이 그 색(이번 연습의 매장 색)을 따른다.
Future<CartItem?> showCafeOptionSheet(
  BuildContext context,
  MenuItem item, {
  ThemeData? theme,
}) {
  return showDialog<CartItem>(
    context: context,
    builder: (_) {
      final sheet = _OptionDialog(item: item);
      return theme == null ? sheet : Theme(data: theme, child: sheet);
    },
  );
}

class _OptionDialog extends StatefulWidget {
  const _OptionDialog({required this.item});

  final MenuItem item;

  @override
  State<_OptionDialog> createState() => _OptionDialogState();
}

class _OptionDialogState extends State<_OptionDialog> {
  static const _hotColor = Color(0xFFD93025);
  static const _icedColor = Color(0xFF1A73E8);

  late final CartItem _draft = CartItem(item: widget.item);

  /// 크기를 직접 골랐는지. 처음 정해진 크기(보통)를 바꾸는 것은 실수가 아니다.
  bool _sizePicked = false;

  void _setTemperature(Temperature t) {
    sayTap(context, t.label);
    // 직접 고른 온도를 다른 것으로 바꾸면 실수로 센다.
    final before = _draft.temperature;
    if (before != null && before != t) missionTracker.mistake('메뉴');
    setState(() => _draft.temperature = t);
  }

  void _setSize(CupSize s) {
    sayTap(context, s.label);
    // 직접 고른 크기를 다른 것으로 바꾸면 실수로 센다.
    if (_sizePicked && _draft.size != s) missionTracker.mistake('메뉴');
    _sizePicked = true;
    setState(() => _draft.size = s);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final item = widget.item;
    final needTemp = item.hasTemperature && _draft.temperature == null;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 고른 메뉴
            Container(
              color: primary.withValues(alpha: 0.08),
              padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
              child: Row(
                children: [
                  MenuPhoto(
                    item: item,
                    size: 72,
                    temperature: _draft.temperature,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          // 차가운 것이 더 비싼 메뉴는 고른 온도의 값을 보여 준다.
                          won(item.priceFor(_draft.temperature)),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '닫기',
                    iconSize: 32,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.hasTemperature) ...[
                      const _SectionTitle('온도', mustPick: true),
                      Row(
                        children: [
                          Expanded(
                            child: _OptionTile(
                              emoji: '🔥',
                              label: Temperature.hot.label,
                              color: _hotColor,
                              selected: _draft.temperature == Temperature.hot,
                              onTap: () => _setTemperature(Temperature.hot),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _OptionTile(
                              emoji: '🧊',
                              label: Temperature.iced.label,
                              note: item.icedExtra > 0
                                  ? '+${won(item.icedExtra)}'
                                  : null,
                              color: _icedColor,
                              selected: _draft.temperature == Temperature.iced,
                              onTap: () => _setTemperature(Temperature.iced),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                    ],
                    // 크기를 고르는 메뉴만(지금 세 카페에는 없다).
                    if (item.hasSize) ...[
                      const _SectionTitle('크기'),
                      Row(
                        children: [
                          for (final s in CupSize.values) ...[
                            Expanded(
                              child: _OptionTile(
                                icon: Icons.local_cafe,
                                iconSize: s == CupSize.regular ? 30 : 42,
                                label: s.label,
                                note: s.extraPrice == 0
                                    ? '추가 금액 없음'
                                    : '+${won(s.extraPrice)}',
                                color: primary,
                                selected: _draft.size == s,
                                onTap: () => _setSize(s),
                              ),
                            ),
                            if (s != CupSize.values.last)
                              const SizedBox(width: 12),
                          ],
                        ],
                      ),
                      const SizedBox(height: 18),
                    ],
                    Row(
                      children: [
                        const Expanded(child: _SectionTitle('수량', gap: 0)),
                        QtyStepper(
                          quantity: _draft.quantity,
                          onMinus: _draft.quantity > 1
                              ? () => setState(() => _draft.quantity--)
                              : null,
                          onPlus: _draft.quantity < 9
                              ? () => setState(() => _draft.quantity++)
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (needTemp)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        '따뜻하게/차갑게를 골라 주세요',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: _hotColor,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: () {
                            sayTap(context, '취소');
                            Navigator.of(context).pop();
                          },
                          child: const Text('취소'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 4,
                        child: ElevatedButton(
                          onPressed: needTemp
                              ? null
                              : () {
                                  sayTap(context, '담기');
                                  Navigator.of(context).pop(_draft);
                                },
                          child: Text('${won(_draft.total)} 담기'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.mustPick = false, this.gap = 8});

  final String text;

  /// 꼭 골라야 하는 항목이면 '필수' 표시를 붙인다.
  final bool mustPick;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: Row(
        children: [
          Text(
            text,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          if (mustPick) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFD93025),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '필수',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 옵션 하나를 고르는 큰 타일. 고르면 테두리와 바탕이 [color]로 바뀐다.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.icon,
    this.iconSize = 36,
    this.note,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final String? emoji;
  final IconData? icon;
  final double iconSize;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? color : Colors.black87;
    return Material(
      color: selected ? color.withValues(alpha: 0.10) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? color : Colors.grey.shade400,
              width: selected ? 3 : 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 44,
                child: Center(
                  child: emoji != null
                      ? Text(
                          emoji!,
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(fontSize: 34),
                        )
                      : Icon(icon, size: iconSize, color: fg),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(Icons.check_circle, size: 22, color: color),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
              if (note != null)
                Text(
                  note!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: Colors.black54),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
