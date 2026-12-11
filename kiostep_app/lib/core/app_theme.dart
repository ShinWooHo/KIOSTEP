import 'package:material_ui/material_ui.dart';

/// 고령층용 테마: 큰 글씨, 큰 터치 영역, 높은 대비.
/// 색상/크기는 여기서만 바꾸면 전체 화면에 반영됩니다.
class AppTheme {
  AppTheme._();

  static const background = Color(0xFFFFFCF3);
  static const heading = Color(0xFF242D43);
  static const body = Color(0xFF434952);
  static const practiceSurface = Color(0xFFE5EFE6);
  static const practiceGreen = Color(0xFF48694E);
  static const practiceBorder = Color(0xFFB5C7B7);
  static const missionSurface = Color(0xFFF6E9D9);
  static const missionBrown = Color(0xFF985C37);
  static const missionInk = Color(0xFF834D2E);
  static const missionBorder = Color(0xFFD5BDA6);
  static const rule = Color(0xFFD8D8CA);
  static const error = Color(0xFF962F34);
  static const primary = practiceGreen;
  static const accent = missionBrown;

  /// 버튼 최소 높이. 손가락이 불편한 사용자도 누르기 쉽게 크게 잡습니다.
  static const double buttonHeight = 72;
  static const double pagePadding = 20;

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: accent,
      surface: background,
      onSurface: body,
      onSurfaceVariant: body,
      primaryContainer: practiceSurface,
      onPrimaryContainer: practiceGreen,
      secondaryContainer: missionSurface,
      onSecondaryContainer: missionInk,
      error: error,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: heading,
          fontSize: 28,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: TextStyle(
          color: heading,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
        bodyLarge: TextStyle(color: body, fontSize: 20),
        bodyMedium: TextStyle(color: body, fontSize: 18),
        labelLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: heading,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: rule)),
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: heading,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(buttonHeight),
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size.fromHeight(buttonHeight),
          side: const BorderSide(color: primary, width: 2),
          textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        labelStyle: TextStyle(fontSize: 20),
      ),
    );
  }
}
