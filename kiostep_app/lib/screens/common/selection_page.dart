import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';

/// 연습 방식과 미션 목록에서만 쓰는, 제본 장식 없는 선택 화면.
class SelectionPage extends StatelessWidget {
  const SelectionPage({
    super.key,
    required this.type,
    required this.title,
    required this.guide,
    this.showAd = false,
    required this.child,
  });
  final BusinessType type;
  final String title;
  final String guide;
  final bool showAd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final compact = showAd && MediaQuery.sizeOf(context).height < 700;
    return NotebookTheme(
      child: KioskScaffold(
        title: title,
        wrapTitle: true,
        guide: guide.replaceAll('\u00a0', ' '),
        showGuide: false,
        showAd: showAd,
        body: ColoredBox(
          color: NotebookPaper.paper,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, compact ? 12 : 28, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            type.emoji,
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(fontSize: 29),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${type.label} 키오스크',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: NotebookPaper.mutedInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: compact ? 6 : 12),
                    Semantics(
                      header: true,
                      child: SelectionText(
                        guide,
                        style: const TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                          letterSpacing: -.8,
                          color: NotebookPaper.ink,
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 14 : 24),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 짧은 어절과 수량은 함께 읽히게 하고, 긴 문자열은 화면 너비에 맞게 줄바꿈한다.
class SelectionText extends StatelessWidget {
  const SelectionText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;
  static final _word = RegExp(r'\S+');

  static final _quantity = RegExp(r'(^|\s)(한|두|세|네|\d+) (잔|개|명|장)(?=\s|$)');

  @override
  Widget build(BuildContext context) {
    final grouped = text.replaceAllMapped(
      _quantity,
      (m) => '${m[1]}${m[2]}\u00a0${m[3]}',
    );
    final display = grouped.replaceAllMapped(_word, (match) {
      final word = match[0]!;
      return word.length <= 7 ? word.characters.join('\u2060') : word;
    });
    return Text.rich(
      TextSpan(text: display, semanticsLabel: text.replaceAll('\u00a0', ' ')),
      style: style,
    );
  }
}
