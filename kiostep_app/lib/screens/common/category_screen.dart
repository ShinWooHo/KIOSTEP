import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/screens/common/category_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import 'mode_select_screen.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  static const _subject = '어떤 키오스크를';
  static const _question = '연습할까요?';
  static const _guide = '$_subject $_question';

  @override
  Widget build(BuildContext context) {
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.CategoryScreen();
    final page = KioskScaffold(
      title: '업종 선택',
      wrapTitle: true,
      guide: _guide,
      showGuide: false,
      showMic: true,
      showAd: true,
      body: ColoredBox(
        color: NotebookPaper.paper,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    label: _guide,
                    excludeSemantics: true,
                    child: const DefaultTextStyle(
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.28,
                        letterSpacing: -.8,
                        color: NotebookPaper.ink,
                      ),
                      child: Wrap(
                        spacing: 7,
                        children: [Text(_subject), Text(_question)],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const TornMenuPaper(
                    color: Color(0xFFE6EFE6),
                    child: _CategoryMenu(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return NotebookTheme(
      child: LayoutBuilder(
        builder: (context, bounds) {
          final dialogs = DialogTheme.of(context);
          // 작은 화면에서도 음성 안내창 제목을 원래 글씨 크기로 표시한다.
          final narrow =
              bounds.maxWidth < MediaQuery.textScalerOf(context).scale(280);
          return DialogTheme(
            data: narrow
                ? dialogs.copyWith(
                    insetPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 24,
                    ),
                  )
                : dialogs,
            child: page,
          );
        },
      ),
    );
  }
}

class _CategoryMenu extends StatelessWidget {
  const _CategoryMenu();
  static const _rule = Color(0xFFB8CABB);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // 가장 긴 업종명이 들어갈 너비를 먼저 확보하고 남는 공간으로 열 수를 정한다.
      final minWidth = MediaQuery.textScalerOf(context).scale(21) * 5.2 + 24;
      final columns = ((box.maxWidth + 1) / (minWidth + 1)).floor().clamp(1, 3);
      const types = BusinessType.values;
      return Column(
        children: [
          for (var start = 0; start < types.length; start += columns) ...[
            if (start > 0) const Divider(height: 1, thickness: 1, color: _rule),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var col = 0; col < columns; col++) ...[
                    if (col > 0)
                      const VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: _rule,
                      ),
                    Expanded(
                      child: start + col < types.length
                          ? _CategoryButton(
                              type: types[start + col],
                              singleColumn: columns == 1,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({required this.type, required this.singleColumn});
  final BusinessType type;
  final bool singleColumn;

  @override
  Widget build(BuildContext context) {
    final hint = switch (type) {
      BusinessType.cafe => '음료 주문',
      BusinessType.train => '승차권 예매',
      BusinessType.hospital => '접수·수납',
      BusinessType.fastfood => '햄버거 주문',
      BusinessType.cinema => '영화표 예매',
      BusinessType.airport => '탑승권 발급',
    };
    final emoji = ExcludeSemantics(
      child: Text(
        type.emoji,
        textScaler: TextScaler.noScaling,
        style: const TextStyle(fontSize: 36, height: 1.15),
      ),
    );
    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: singleColumn
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          type.label,
          style: const TextStyle(
            color: NotebookPaper.ink,
            fontSize: 21,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          hint,
          style: const TextStyle(
            color: NotebookPaper.mutedInk,
            fontSize: 16,
            height: 1.35,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
    return OutlinedButton(
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size(0, 78),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            backgroundColor: Colors.transparent,
            foregroundColor: NotebookPaper.pen,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? const BorderSide(color: NotebookPaper.pen, width: 2)
                  : BorderSide.none,
            ),
          ),
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ModeSelectScreen(type: type))),
      child: singleColumn
          ? Row(
              children: [
                emoji,
                const SizedBox(width: 16),
                Expanded(child: label),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: NotebookPaper.mutedInk,
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [emoji, const SizedBox(height: 6), label],
            ),
    );
  }
}
