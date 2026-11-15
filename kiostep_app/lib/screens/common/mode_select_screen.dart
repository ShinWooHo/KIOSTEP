import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/practice_flow.dart';
import '../../data/models.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../cafe/cafe_dining_screen.dart';
import '../hospital/hospital_home_screen.dart';
import '../train/departure_screen.dart';
import 'mission_select_screen.dart';

class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key, required this.type});

  final BusinessType type;

  /// 업종별 연습 첫 화면 (연습하기·미션하기 공통).
  static Widget _firstScreen(BusinessType type) => switch (type) {
        BusinessType.train => const DepartureScreen(),
        BusinessType.cafe => const CafeDiningScreen(),
        BusinessType.hospital => const HospitalHomeScreen(),
      };

  void _start(BuildContext context, PracticeMode mode) {
    // 연습을 끝내면 이 화면(연습하기) 또는 미션 목록(미션하기)으로 돌아온다.
    final Route<void> next = switch (mode) {
      PracticeMode.practice => practiceFlowRoute((_) => _firstScreen(type)),
      PracticeMode.mission => MaterialPageRoute(
          builder: (_) => MissionSelectScreen(
            type: type,
            startFlow: (_) => _firstScreen(type),
          ),
        ),
    };
    Navigator.of(context).push(next);
  }

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '${type.emoji} ${type.label}',
      guide: '연습하기와 미션하기 중 골라 주세요.',
      showAd: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          for (final mode in PracticeMode.values) ...[
            BigChoiceButton(
              label: mode.label,
              subtitle: mode.description,
              onTap: () => _start(context, mode),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
