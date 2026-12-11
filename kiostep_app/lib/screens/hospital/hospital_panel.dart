import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';

/// 짧은 업무는 화면 중앙에, 긴 입력 양식은 스크롤 가능한 한 장에 배치한다.
class HospitalPanel extends StatelessWidget {
  const HospitalPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.background,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Container(
            width: 720,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xffccdadd)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
