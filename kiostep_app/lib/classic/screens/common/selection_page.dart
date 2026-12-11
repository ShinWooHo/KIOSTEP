import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/models.dart';

import '../../widgets/kiosk_scaffold.dart';

class SelectionPage extends StatelessWidget {
  const SelectionPage({
    super.key,
    required this.type,
    required this.guide,
    required this.child,
    this.bottom,
  });
  final BusinessType type;
  final String guide;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => KioskScaffold(
    title: '${type.emoji} ${type.label} 미션',
    wrapTitle: true,
    guide: guide,
    bottom: bottom,
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      child: child,
    ),
  );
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
