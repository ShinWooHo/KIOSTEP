import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../data/cafe_models.dart';

/// 메뉴를 누르면 아래에서 올라오는 옵션 창 (온도, 크기, 수량).
/// 담기를 누르면 [CartItem], 닫으면 null.
/// [theme]을 주면 창 안의 버튼이 그 색(이번 연습의 매장 색)을 따른다.
Future<CartItem?> showCafeOptionSheet(
  BuildContext context,
  MenuItem item, {
  ThemeData? theme,
}) {
  return showModalBottomSheet<CartItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) {
      final sheet = _OptionSheet(item: item);
      return theme == null ? sheet : Theme(data: theme, child: sheet);
    },
  );
}

class _OptionSheet extends StatefulWidget {
  const _OptionSheet({required this.item});

  final MenuItem item;

  @override
  State<_OptionSheet> createState() => _OptionSheetState();
}

class _OptionSheetState extends State<_OptionSheet> {
  late final CartItem _draft = CartItem(item: widget.item);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    final needTemp = item.hasTemperature && _draft.temperature == null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppTheme.pagePadding, 0, AppTheme.pagePadding, AppTheme.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(item.emoji, style: const TextStyle(fontSize: 48)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(item.name,
                        style: theme.textTheme.headlineMedium)),
              ],
            ),
            if (item.hasTemperature) ...[
              const SizedBox(height: 20),
              Text('온도', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              _segmented<Temperature>(
                values: Temperature.values,
                selected: _draft.temperature,
                label: (t) => t == Temperature.hot ? '🔥 ${t.label}' : '🧊 ${t.label}',
                onSelect: (t) => setState(() => _draft.temperature = t),
              ),
            ],
            const SizedBox(height: 20),
            Text('크기', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            _segmented<CupSize>(
              values: CupSize.values,
              selected: _draft.size,
              label: (s) =>
                  s.extraPrice == 0 ? s.label : '${s.label} (+${won(s.extraPrice)})',
              onSelect: (s) => setState(() => _draft.size = s),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Text('수량', style: theme.textTheme.titleLarge),
                const Spacer(),
                IconButton.outlined(
                  iconSize: 32,
                  icon: const Icon(Icons.remove),
                  onPressed: _draft.quantity > 1
                      ? () => setState(() => _draft.quantity--)
                      : null,
                ),
                SizedBox(
                  width: 56,
                  child: Text('${_draft.quantity}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium),
                ),
                IconButton.outlined(
                  iconSize: 32,
                  icon: const Icon(Icons.add),
                  onPressed: _draft.quantity < 9
                      ? () => setState(() => _draft.quantity++)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: needTemp ? null : () => Navigator.of(context).pop(_draft),
              child: Text(needTemp
                  ? '따뜻하게/차갑게를 골라 주세요'
                  : '${won(_draft.total)} 담기'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segmented<T>({
    required List<T> values,
    required T? selected,
    required String Function(T) label,
    required ValueChanged<T> onSelect,
  }) {
    return Row(
      children: [
        for (final v in values) ...[
          Expanded(
            child: SizedBox(
              height: AppTheme.buttonHeight,
              child: v == selected
                  ? ElevatedButton(
                      onPressed: () => onSelect(v), child: Text(label(v)))
                  : OutlinedButton(
                      onPressed: () => onSelect(v), child: Text(label(v))),
            ),
          ),
          if (v != values.last) const SizedBox(width: 12),
        ],
      ],
    );
  }
}
