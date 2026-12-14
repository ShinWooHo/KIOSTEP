import 'package:material_ui/material_ui.dart';

import '../../widgets/kiosk_card_grid.dart';
import '../../widgets/practice_tone.dart';

/// 병원 창구 고유색(접수 남색, 수납 청록, 단말기 먹색)과 그 색을 옅게 푼 카드 톤.
abstract final class HospitalTone {
  static const navy = Color(0xff163e61);
  static const teal = Color(0xff11594f);
  static const slate = Color(0xff364753);
  static const terminal = Color(0xff243646);
  // 바탕은 원래 창구 색(옅은 하늘·옅은 민트)을 그대로 쓰고 테두리만 고유색에서 만든다.
  static ToneColors reception(BuildContext context) => ToneColors(
    navy,
    const Color(0xffeef4f9),
    PracticePalette.of(context).brand(navy).border,
  );
  static ToneColors payment(BuildContext context) => ToneColors(
    teal,
    const Color(0xffebf5f1),
    PracticePalette.of(context).brand(teal).border,
  );

  /// 매장 색을 흰 바탕에 옅게 푼 색(크림색과 섞으면 파랑이 잿빛이 된다).
  static Color tint(Color color, [double t = .08]) =>
      Color.lerp(Colors.white, color, t)!;

  /// 바깥 바탕: 크림색 종이에 병원의 차가운 하늘색을 살짝 섞는다.
  static final page = Color.lerp(ToneColors.paper, const Color(0xffe9f0f2), .55)!;

  /// 안쪽 판: 거의 흰 크림색.
  static const sheet = Color(0xFFFDFDFD);

  /// 아이콘을 담는 옅은 동그라미.
  static Widget iconDot(BuildContext context, IconData icon, Color color, {double size = 44}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: sheet,
          shape: BoxShape.circle,
          border: Border.all(color: PracticePalette.of(context).brand(color).border),
        ),
        child: Icon(icon, color: color, size: size * .6),
      );
}

/// 짧은 업무는 화면 중앙에, 긴 입력 양식은 스크롤 가능한 한 장에 배치한다.
class HospitalPanel extends StatelessWidget {
  const HospitalPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HospitalTone.page,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Container(
            width: 720,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HospitalTone.sheet,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: HospitalTone.reception(context).border),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class HospitalChoices extends StatelessWidget {
  const HospitalChoices({
    super.key,
    required this.children,
    required this.minPairWidth,
    this.gap = 10,
  });

  /// 두 항목을 나란히 읽을 수 있는 최소 너비. null이면 한 줄에 한 항목을 둔다.
  final double? minPairWidth;
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final threshold = minPairWidth;
      final scale = MediaQuery.textScalerOf(context).scale(20) / 20;
      return KioskCardGrid(
        columns: threshold != null && constraints.maxWidth >= threshold * scale
            ? 2
            : 1,
        gap: gap,
        children: children,
      );
    },
  );
}
