import 'package:material_ui/material_ui.dart';

import '../classic/widgets/notebook_theme.dart' as blue;
import '../core/app_settings.dart';

import 'notebook_paper.dart';

/// 일반 앱 화면이나 안내창 한 개에만 적용한다. 새로 여는 연습 라우트에는 전달되지 않는다.
class NotebookTheme extends StatelessWidget {
  const NotebookTheme({super.key, required this.child});
  final Widget child;

  static const mint = Color(0xffe4efdf);
  static const greenInk = Color(0xff355b40);
  static const radius = BorderRadius.all(Radius.circular(16));
  static const shape = StadiumBorder();

  static ButtonStyle outlined({double height = 56}) => OutlinedButton.styleFrom(
    minimumSize: Size(0, height),
    foregroundColor: NotebookPaper.pen,
    backgroundColor: Colors.white,
    side: const BorderSide(color: NotebookPaper.ink, width: 2),
    shape: shape,
    textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
  );

  @override
  Widget build(BuildContext context) {
    if (useClassicUi(context)) {
      return Theme(data: blue.NotebookTheme.dataOf(context), child: child);
    }
    final base = Theme.of(context);
    final scheme = base.colorScheme.copyWith(
      primary: NotebookPaper.pen,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xffddf5e8),
      onPrimaryContainer: NotebookPaper.ink,
      secondary: greenInk,
      secondaryContainer: mint,
      onSecondaryContainer: greenInk,
      surface: NotebookPaper.paper,
      onSurface: NotebookPaper.ink,
      onSurfaceVariant: NotebookPaper.mutedInk,
      outlineVariant: NotebookPaper.rule,
    );
    return Theme(
      data: base.copyWith(
        colorScheme: scheme,
        scaffoldBackgroundColor: NotebookPaper.desk,
        textTheme: base.textTheme.apply(
          bodyColor: NotebookPaper.ink,
          displayColor: NotebookPaper.ink,
        ),
        appBarTheme: base.appBarTheme.copyWith(
          centerTitle: false,
          titleSpacing: 8,
          toolbarHeight: MediaQuery.textScalerOf(context).scale(21) > 26
              ? 80
              : 64,
          elevation: 0,
          scrolledUnderElevation: 0,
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
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            minimumSize: const Size(0, 60),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            backgroundColor: NotebookPaper.pen,
            foregroundColor: Colors.white,
            textStyle: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
            shape: shape,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(style: outlined()),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 52),
            shape: shape,
            textStyle: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: NotebookPaper.pen,
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: NotebookPaper.ink, width: 2),
          ),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: NotebookPaper.paper,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(24)),
            side: BorderSide(color: NotebookPaper.ink, width: 2),
          ),
          titleTextStyle: TextStyle(
            color: NotebookPaper.ink,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
          contentTextStyle: TextStyle(
            color: NotebookPaper.ink,
            fontSize: 19,
            height: 1.4,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// 다이얼로그는 자체 라우트이므로 여는 위치와 관계없이 노트 테마를 적용한다.
Future<T?> showNotebookDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  builder: (_) => NotebookTheme(child: Builder(builder: builder)),
);
