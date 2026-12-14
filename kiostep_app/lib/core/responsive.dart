import 'package:material_ui/material_ui.dart';

/// 폰/태블릿 구분. 짧은 변이 600dp 이상이면 태블릿으로 봅니다.
extension Responsive on BuildContext {
  bool get isTablet => MediaQuery.sizeOf(this).shortestSide >= 600;

  /// 가로가 넓은 화면(태블릿 가로 등)
  bool get isWide => MediaQuery.sizeOf(this).width >= 840;

  /// 격자 칸 수: 폰 2, 태블릿 3, 넓은 화면 4
  int gridColumns({int phone = 2, int tablet = 3, int wide = 4}) =>
      isWide ? wide : (isTablet ? tablet : phone);
}
