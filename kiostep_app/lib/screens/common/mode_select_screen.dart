import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/screens/common/mode_select_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../../core/practice_flow.dart';
import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_theme.dart';
import 'practice_mode_panel.dart';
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
  BusinessType.cafe => switch (CafeBrand.byId(
    currentMission.value?.cafeBrand,
  )) {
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

/// 홈과 둘러보기에서 같은 연습 방식을 고른다.
class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key, required this.type});

  final BusinessType type;

  void _start(BuildContext context, PracticeMode mode) {
    Navigator.of(context).push(practiceModeRoute(type, mode));
  }

  @override
  Widget build(BuildContext context) {
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.ModeSelectScreen(type: type);
    return NotebookTheme(
      child: KioskScaffold(
        title: '연습 방식',
        wrapTitle: true,
        guide: '어떻게 연습할까요?',
        showGuide: false,
        showAd: true,
        body: PracticeModePanel(
          type: type,
          onSelect: (mode) => _start(context, mode),
        ),
      ),
    );
  }
}
