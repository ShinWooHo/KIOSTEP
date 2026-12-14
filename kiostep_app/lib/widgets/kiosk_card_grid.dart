import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 같은 행의 카드는 가장 긴 내용에 맞춰 높이를 공유한다.
/// 마지막 행은 앞 행의 카드 너비를 유지한 채 가운데에 놓는다.
class KioskCardGrid extends StatelessWidget {
  const KioskCardGrid({
    super.key,
    required this.columns,
    required this.gap,
    required this.children,
  }) : assert(columns > 0),
       assert(gap >= 0);

  final int columns;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (columns == 1 || children.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: children,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        final rows = <Widget>[];
        for (var start = 0; start < children.length; start += columns) {
          final end = math.min(start + columns, children.length);
          final count = end - start;
          rows.add(
            SizedBox(
              width: cardWidth * count + gap * (count - 1),
              child: count == 1 ? children[start] : _row(start, end),
            ),
          );
        }
        return SizedBox(
          width: constraints.maxWidth,
          child: Column(spacing: gap, children: rows),
        );
      },
    );
  }

  Widget _row(int start, int end) => Table(
    defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
    columnWidths: {
      for (var i = 1; i < end - start; i++) 2 * i - 1: FixedColumnWidth(gap),
    },
    children: [
      TableRow(
        children: [
          for (var i = start; i < end; i++) ...[
            if (i > start) const SizedBox.shrink(),
            children[i],
          ],
        ],
      ),
    ],
  );
}
