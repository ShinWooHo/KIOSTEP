import 'package:material_ui/material_ui.dart';
// 다음 화면은 설정을 보고 모양을 고르는 화면으로 연다(직관적인 화면을 끄면 바로 새 화면이 되게).
import 'package:kiostep_app/screens/common/mission_select_screen.dart' as screens;

import 'package:kiostep_app/core/practice_flow.dart';
import 'package:kiostep_app/data/models.dart';

import '../../widgets/kiosk_scaffold.dart';

import 'practice_mode_panel.dart';

import 'package:kiostep_app/data/cafe_kiosk_layout.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/screens/airport/airport_kiosk.dart';
import 'package:kiostep_app/screens/cafe/cafe_brand_screen.dart';
import 'package:kiostep_app/screens/cinema/cinema_kiosk.dart';
import 'package:kiostep_app/screens/fastfood/fastfood_kiosk.dart';
import 'package:kiostep_app/screens/cafe/cafe_dining_screen.dart';
import 'package:kiostep_app/screens/hospital/hospital_home_screen.dart';
import 'package:kiostep_app/screens/train/train_start_screen.dart';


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
        builder: (_) => screens.MissionSelectScreen(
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
    return KioskScaffold(
      title: '${type.emoji} ${type.label}',
      wrapTitle: true,
      guide: '어떻게 연습할까요?',
      showAd: true,
      body: PracticeModePanel(onSelect: (mode) => _start(context, mode)),
    );
  }
}
