import 'package:material_ui/material_ui.dart';

/// 문장 끝의 '주세요.' 또는 '있어요.'가 음절 사이에서 갈라지지 않게 한다.
class KoreanGuideText extends StatelessWidget {
  const KoreanGuideText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  static final _ending = RegExp(r'[가-힣]*요[.!?](?=\s|$)');

  @override
  Widget build(BuildContext context) {
    final display = text.replaceAllMapped(
      _ending,
      (match) => match[0]!.split('').join('\u2060'),
    );
    return Text(
      display,
      semanticsLabel: text,
      style: style,
      textAlign: textAlign,
    );
  }
}
