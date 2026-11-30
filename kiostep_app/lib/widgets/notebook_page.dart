import 'package:material_ui/material_ui.dart';

import 'kiosk_scaffold.dart';
import 'notebook_paper.dart';

/// 첫 화면(오늘의 미션)과 같은 모양의 화면 틀.
/// 종이색 맨 위 줄, 책상색 바탕, 그 위에 줄 쳐진 노트 한 장. 노트 맨 위에는
/// 형광펜으로 그은 큰 제목([heading])과 한 줄 안내([guide])가 온다.
class NotebookPage extends StatelessWidget {
  const NotebookPage({
    super.key,
    required this.title,
    required this.heading,
    required this.guide,
    required this.child,
    this.bottom,
  });

  /// 맨 위 줄의 제목.
  final String title;

  /// 노트 위의 큰 제목.
  final String heading;

  /// 큰 제목 아래 한 줄. 화면이 열리면 읽어 주는 안내이기도 하다.
  final String guide;
  final Widget child;
  final Widget? bottom;

  /// 노트 화면에 쓰는 단추 모양(파란 펜 색 테두리, 조금 둥근 모서리).
  static ButtonStyle outlinedButton({double height = 56}) =>
      OutlinedButton.styleFrom(
        minimumSize: Size(0, height),
        foregroundColor: NotebookPaper.pen,
        backgroundColor: Colors.white,
        side: const BorderSide(color: NotebookPaper.pen, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        appBarTheme: theme.appBarTheme.copyWith(
          centerTitle: false,
          elevation: 0,
          backgroundColor: NotebookPaper.paper,
          foregroundColor: NotebookPaper.ink,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: const TextStyle(
            color: NotebookPaper.ink,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
          shape: const Border(bottom: BorderSide(color: NotebookPaper.rule)),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: outlinedButton(height: 64),
        ),
      ),
      child: KioskScaffold(
        title: title,
        guide: guide,
        showGuide: false,
        bottom: bottom,
        body: ColoredBox(
          color: NotebookPaper.desk,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 716),
                child: NotebookPaper(
                  pageId: null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          header: true,
                          child: NotebookHeading(heading),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        guide,
                        style: const TextStyle(
                          fontSize: 17,
                          color: NotebookPaper.mutedInk,
                        ),
                      ),
                      const SizedBox(height: 18),
                      child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: child,
    );
  }
}
