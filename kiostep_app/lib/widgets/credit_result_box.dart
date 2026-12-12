import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../data/mission_repository.dart';
import 'practice_tone.dart';

/// F-CR02 미션 결과 아래에 붙는 크레딧 안내. 받았는지, 못 받았다면 왜인지 알려 준다.
/// 카페 주문 완료 화면과 기차 승차권 화면이 함께 쓴다.
class CreditResultBox extends StatelessWidget {
  const CreditResultBox({super.key, required this.credit, required this.amount});

  final MissionCredit credit;

  /// 받은(받을 수 있었던) 크레딧.
  final int amount;

  @override
  Widget build(BuildContext context) {
    final (icon, title, note) = switch (credit) {
      MissionCredit.earned => (
        Icons.savings_outlined,
        '${credits(amount)}을 받았어요!',
        '크레딧은 크레딧샵에서 교환권으로 바꿀 수 있어요.',
      ),
      MissionCredit.alreadyToday => (
        Icons.event_available_outlined,
        '오늘 크레딧은 이미 받았어요',
        '크레딧은 하루에 한 번 받아요. 내일 또 도전해 보세요.',
      ),
      _ => (
        Icons.face_retouching_natural_outlined,
        '크레딧은 받지 못했어요',
        '나이 확인이 되지 않아서예요. 첫 화면에서 얼굴로 나이를 확인하면 받을 수 있어요.',
      ),
    };
    final tone = PracticePalette.of(context).credit;
    return SizedBox(
      width: double.infinity,
      child: ToneCard(
        tone: tone,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ToneDot(icon: icon, color: tone.accent, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: ToneColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 19,
                      height: 1.4,
                      color: ToneColors.mutedInk,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
