import 'package:material_ui/material_ui.dart';

import 'kiosk_scaffold.dart';
import 'notebook_paper.dart';
import 'notebook_theme.dart';

class NotebookPage extends StatelessWidget {
  const NotebookPage({
    super.key,
    required this.title,
    this.heading,
    required this.guide,
    required this.child,
    this.bottom,
    this.showAd = false,
    this.showMic = false,
  });

  /// 맨 위 줄의 제목.
  final String title;

  /// 본문의 큰 제목.
  final String? heading;

  /// 큰 제목 아래 한 줄. 화면이 열리면 읽어 주는 안내이기도 하다.
  final String guide;
  final Widget child;
  final Widget? bottom;
  final bool showAd;
  final bool showMic;

  static ButtonStyle outlinedButton({double height = 56}) =>
      NotebookTheme.outlined(height: height);

  @override
  Widget build(BuildContext context) {
    return NotebookTheme(
      child: KioskScaffold(
        title: title,
        wrapTitle: true,
        guide: guide,
        showGuide: false,
        showAd: showAd,
        showMic: showMic,
        bottom: bottom == null
            ? null
            : Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 716),
                  child: SizedBox(width: double.infinity, child: bottom),
                ),
              ),
        body: NotebookScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  header: true,
                  child: NotebookHeading(
                    heading ?? guide,
                    fontSize: heading == null ? 24 : 32,
                  ),
                ),
              ),
              if (heading != null) ...[
                const SizedBox(height: 8),
                Text(
                  guide,
                  style: const TextStyle(
                    fontSize: 17,
                    color: NotebookPaper.mutedInk,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class NotebookScroll extends StatelessWidget {
  const NotebookScroll({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: NotebookPaper.desk,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 716),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}

class NotebookHeading extends StatelessWidget {
  const NotebookHeading(this.text, {super.key, this.fontSize = 32});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: NotebookPaper.ink,
      ),
    );
  }
}

class NotebookCard extends StatelessWidget {
  const NotebookCard({
    super.key,
    required this.child,
    this.color = const Color(0xF2FFFFFF),
    this.borderColor = NotebookPaper.rule,
    this.borderWidth = 1,
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: NotebookTheme.radius,
        side: BorderSide(color: borderColor, width: borderWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: child,
      ),
    );
  }
}
