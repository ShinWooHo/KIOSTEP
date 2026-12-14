import 'package:material_ui/material_ui.dart';

import 'kiosk_scaffold.dart';
import 'notebook_paper.dart';
import 'notebook_sheet.dart' show NotebookUnderline;
import 'notebook_theme.dart';

/// 첫 화면(오늘의 미션)과 같은 모양의 화면 틀.
/// 종이색 맨 위 줄, 책상색 바탕, 그 위에 줄 쳐진 노트 한 장. 노트 맨 위에는
/// 형광펜으로 그은 큰 제목([heading])과 한 줄 안내([guide])가 온다.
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

  /// 노트 위의 큰 제목.
  final String? heading;

  /// 큰 제목 아래 한 줄. 화면이 열리면 읽어 주는 안내이기도 하다.
  final String guide;
  final Widget child;
  final Widget? bottom;
  final bool showAd;
  final bool showMic;

  /// 노트 화면에 쓰는 단추 모양(파란 펜 색 테두리, 조금 둥근 모서리).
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
                  child: heading == null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              guide,
                              style: const TextStyle(
                                fontSize: 24,
                                height: 1.35,
                                fontWeight: FontWeight.w800,
                                color: NotebookPaper.ink,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const NotebookUnderline(),
                          ],
                        )
                      : NotebookHeading(heading!),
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

/// 짧은 화면이나 키보드 위에서는 종이 전체를 스크롤한다.
class NotebookScroll extends StatelessWidget {
  const NotebookScroll({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: NotebookPaper.desk,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 716),
          child: NotebookPaper(pageId: null, child: child),
        ),
      ),
    ),
  );
}

/// 노트 위의 큰 제목. 글자 아래쪽에 형광펜을 그은 모양이다(첫 화면의 '오늘의 미션'과 같다).
class NotebookHeading extends StatelessWidget {
  const NotebookHeading(this.text, {super.key, this.fontSize = 32});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.73, 0.73, 0.93, 0.93],
          colors: [
            Colors.transparent,
            Color(0xFFE7D9A1),
            Color(0xFFE7D9A1),
            Colors.transparent,
          ],
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.22,
          letterSpacing: -1.2,
          color: NotebookPaper.ink,
        ),
      ),
    );
  }
}

/// 노트 위에 올려 두는 메모 한 장(통계 상자, 기록 한 건). 종이보다 조금 밝고 가는 테두리가 있다.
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
