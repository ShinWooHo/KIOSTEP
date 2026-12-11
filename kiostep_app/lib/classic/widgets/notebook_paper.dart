import 'package:material_ui/material_ui.dart';

import 'package:kiostep_app/core/app_theme.dart';

/// 학습 화면과 키오스크 안내창에서 공통으로 쓰는 색상.
abstract final class NotebookPaper {
  static const paper = Colors.white;
  static const ink = Color(0xFF182230);
  static const mutedInk = Color(0xFF49525E);
  static const pen = AppTheme.primary;
  static const rule = Color(0xFFBFC8D5);
  static const desk = AppTheme.background;
}
