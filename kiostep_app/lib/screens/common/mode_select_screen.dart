import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/practice_flow.dart';
import '../../data/models.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../data/mission_models.dart';
import '../airport/airport_kiosk.dart';
import '../cafe/cafe_brand_screen.dart';
import '../cinema/cinema_kiosk.dart';
import '../fastfood/fastfood_kiosk.dart';
import '../cafe/cafe_dining_screen.dart';
import '../hospital/hospital_home_screen.dart';
import '../train/train_start_screen.dart';
import 'mission_select_screen.dart';

/// 업종별 연습 첫 화면 (연습하기·미션하기 공통).
/// 카페는 어느 카페인지부터 고른다. 카페가 정해진 미션을 하는 중이면 그 카페로 바로 들어간다.
Widget practiceFirstScreen(BusinessType type) => switch (type) {
  BusinessType.train => const TrainStartScreen(),
  BusinessType.cafe => switch (CafeBrand.byId(currentMission.value?.cafeBrand)) {
    final brand? => CafeDiningScreen(brand: brand),
    null => const CafeBrandScreen(),
  },
  BusinessType.hospital => const HospitalHomeScreen(),
  BusinessType.fastfood => const FastfoodKiosk(),
  BusinessType.cinema => const CinemaKiosk(),
  BusinessType.airport => const AirportKiosk(),
};

/// 고른 업종을 [mode]로 시작하는 길.
/// 연습하기는 바로 연습 화면으로, 미션하기는 그 업종의 미션 목록으로 간다.
/// 연습을 끝내면 이 길을 연 화면(연습하기) 또는 미션 목록(미션하기)으로 돌아온다.
Route<void> practiceModeRoute(BusinessType type, PracticeMode mode) =>
    switch (mode) {
      PracticeMode.practice => practiceFlowRoute(
        (_) => practiceFirstScreen(type),
      ),
      PracticeMode.mission => MaterialPageRoute<void>(
        builder: (_) => MissionSelectScreen(
          type: type,
          startFlow: (_) => practiceFirstScreen(type),
        ),
      ),
    };

/// 업종을 고른 뒤 연습하기/미션하기를 고르는 화면 (로그인 없이 둘러볼 때).
class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key, required this.type});

  final BusinessType type;

  void _start(BuildContext context, PracticeMode mode) {
    Navigator.of(context).push(practiceModeRoute(type, mode));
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
