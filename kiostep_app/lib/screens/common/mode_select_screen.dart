import 'package:material_ui/material_ui.dart';

import '../../core/practice_flow.dart';
import '../../data/models.dart';
import 'selection_page.dart';
import '../../widgets/notebook_paper.dart';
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
    return SelectionPage(
      type: type,
      title: '연습 방식',
      guide: '어떤 방식으로 해\u00a0볼까요?',
      showAd: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final mode in PracticeMode.values) ...[
            if (mode != PracticeMode.values.first) const SizedBox(height: 14),
            _ModeChoice(mode: mode, onPressed: () => _start(context, mode)),
          ],
        ],
      ),
    );
  }
}

class _ModeChoice extends StatelessWidget {
  const _ModeChoice({required this.mode, required this.onPressed});
  final PracticeMode mode;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 700;
    final practice = mode == PracticeMode.practice;
    final title = Text(
      mode.label,
      style: const TextStyle(
        fontSize: 25,
        fontWeight: FontWeight.w800,
        color: NotebookPaper.ink,
      ),
    );
    final accent = practice ? const Color(0xFF355B40) : const Color(0xFF795133);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        minimumSize: Size(
          0,
          (MediaQuery.sizeOf(context).height * .20).clamp(120.0, 174.0),
        ),
        foregroundColor: accent,
        backgroundColor: practice
            ? const Color(0xFFE6EFE6)
            : const Color(0xFFF5E9D9),
        overlayColor: accent,
        side: BorderSide(color: accent.withValues(alpha: .24)),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 16 : 20,
          vertical: compact ? 12 : 20,
        ),
      ),
      onPressed: onPressed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                practice ? Icons.menu_book_outlined : Icons.flag_outlined,
                size: 30,
              ),
              if (compact) ...[
                const SizedBox(width: 10),
                Expanded(child: title),
              ] else
                const Spacer(),
              const Icon(Icons.chevron_right, size: 24),
            ],
          ),
          if (!compact) ...[const SizedBox(height: 12), title],
          const SizedBox(height: 4),
          SelectionText(
            practice ? '안내를 따라 천천히 익혀요.' : '주어진 목표를 스스로 해내요.',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: NotebookPaper.mutedInk,
            ),
          ),
        ],
      ),
    );
  }
}
