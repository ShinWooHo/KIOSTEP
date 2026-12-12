import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/core/app_theme.dart';

/// 매장 테마 안에서 띄운 설정과 공통 안내도 앱의 파란색 테마로 표시한다.
class NotebookTheme extends StatelessWidget {
  const NotebookTheme({super.key, required this.child});
  final Widget child;

  static const mint = Color(0xFFE8F0FC);
  static const greenInk = AppTheme.primary;
  static const radius = BorderRadius.all(Radius.circular(16));
  static const shape = RoundedRectangleBorder(borderRadius: radius);

  static ButtonStyle outlined({double height = 56}) => OutlinedButton.styleFrom(
    minimumSize: Size(0, height),
    foregroundColor: AppTheme.primary,
    backgroundColor: Colors.white,
    side: const BorderSide(color: AppTheme.primary, width: 2),
    shape: shape,
    textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
  );

  static ThemeData dataOf(BuildContext context) {
    final base = AppTheme.light();
    return base.copyWith(
      platform: Theme.of(context).platform,
      appBarTheme: base.appBarTheme.copyWith(
        toolbarHeight: MediaQuery.textScalerOf(context).scale(24) > 30
            ? 80
            : 64,
      ),
      // 공통 화면에는 가로 한 줄에 여러 개가 오는 버튼도 있다.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: base.elevatedButtonTheme.style?.copyWith(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, AppTheme.buttonHeight),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outlined()),
    );
  }

  @override
  Widget build(BuildContext context) =>
      Theme(data: dataOf(context), child: child);
}

Future<T?> showNotebookDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  builder: (_) => NotebookTheme(child: Builder(builder: builder)),
);
