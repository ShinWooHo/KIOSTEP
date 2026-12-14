import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../core/voice_service.dart';
import '../../data/cafe_kiosk_layout.dart';
import '../../widgets/practice_tone.dart';

/// 방금 누른 것의 이름을 소리 내어 읽는다(음성 안내를 켰을 때만).
/// 실제 키오스크에는 없는, 눌린 것을 귀로 확인하게 돕는 기능이다.
void sayTap(BuildContext context, String text) {
  if (AppSettingsScope.of(context).voiceGuideEnabled) voice.speakTap(text);
}

/// 카페 화면 위 단계 줄에 쓰는 이름.
const List<String> cafeStepLabels = ['방법', '메뉴', '확인', '결제'];

/// 카페 화면의 옅은 톤. 글씨·단추 색([ToneColors.accent])은 매장의 진한 색 그대로,
/// 카드 바탕·테두리는 간판 색을 옅게 풀어 만든다. 검은 간판은 글자색(노랑)을 푼다.
ToneColors cafeTone(BuildContext context) {
  final theme = Theme.of(context);
  final accent = theme.colorScheme.primary;
  final sign = theme.appBarTheme.backgroundColor ?? accent;
  final onSign = theme.appBarTheme.foregroundColor ?? accent;
  return _soften(context, accent, sign, onSign);
}

/// [cafeTone]과 같지만 테마 대신 화면 구성에서 바로 만든다.
ToneColors cafeLayoutTone(BuildContext context, CafeKioskLayout layout) =>
    _soften(context, layout.color, layout.brandColor, layout.onBrand);

ToneColors _soften(
  BuildContext context,
  Color accent,
  Color sign,
  Color onSign,
) {
  final source = HSLColor.fromColor(sign).saturation < .15 ? onSign : sign;
  final soft = PracticePalette.of(context).brand(source);
  // 노랑처럼 밝은 색은 테두리가 너무 옅어, 진한 매장 색을 조금 섞는다.
  return ToneColors(accent, soft.fill, Color.lerp(soft.border, accent, .14)!);
}

/// 카페 화면 바탕(크림색 종이에 매장 색이 아주 살짝).
Color cafePaper(BuildContext context) =>
    Color.lerp(ToneColors.paper, cafeTone(context).fill, .25)!;

/// 그림자 없는 꽉 찬 단추(매장 간판 색). 단추 종류는 그대로 두고 모양만 맞춘다.
ButtonStyle cafeFilledStyle() => ElevatedButton.styleFrom(
  elevation: 0,
  shadowColor: Colors.transparent,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
);

/// 취소·건너뛰기 같은 부드러운 테두리 단추.
ButtonStyle cafeSoftOutlinedStyle(BuildContext context) {
  final tone = cafeTone(context);
  return OutlinedButton.styleFrom(
    foregroundColor: tone.accent,
    backgroundColor: tone.fill,
    side: BorderSide(color: tone.border, width: 1.5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  );
}

/// 메뉴 사진 자리. 사진이 없어 이모지를 매장 색 바탕 위에 올린다.
class MenuThumb extends StatelessWidget {
  const MenuThumb({super.key, required this.emoji, this.size = 72});

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tone = cafeTone(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tone.fill,
        border: Border.all(color: tone.border, width: 1.5),
      ),
      // 글씨 크기 설정과 상관없이 동그라미 안에 들어가게 한다.
      child: Text(
        emoji,
        textScaler: TextScaler.noScaling,
        style: TextStyle(fontSize: size * 0.55),
      ),
    );
  }
}

/// 수량 − 숫자 + 묶음. 콜백이 null이면 그 버튼이 꺼진다.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.quantity,
    this.onMinus,
    this.onPlus,
    this.buttonSize = 48,
  });

  final int quantity;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final double buttonSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundButton(
          icon: Icons.remove,
          tooltip: '하나 빼기',
          size: buttonSize,
          onTap: onMinus == null
              ? null
              : () {
                  sayTap(context, '${quantity - 1}개');
                  onMinus!();
                },
        ),
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: buttonSize * 0.9),
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: ToneColors.ink,
            ),
          ),
        ),
        _RoundButton(
          icon: Icons.add,
          tooltip: '하나 더',
          size: buttonSize,
          onTap: onPlus == null
              ? null
              : () {
                  sayTap(context, '${quantity + 1}개');
                  onPlus!();
                },
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final tone = cafeTone(context);
    // 누를 수 있으면 매장 색 동그라미, 못 누르면 옅은 동그라미.
    final color = enabled
        ? Colors.white
        : Color.lerp(tone.border, ToneColors.mutedInk, .35)!;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? tone.accent : tone.fill,
        shape: CircleBorder(
          side: BorderSide(
            color: enabled ? tone.accent : tone.border,
            width: 1.5,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: color, size: size * 0.58),
          ),
        ),
      ),
    );
  }
}

/// 흰 바탕에 매장 색을 옅게 푼 얇은 테두리 판(그림자 없음).
/// 카페 화면의 카드 모양을 한 곳에서 맞춘다.
class KioskPanel extends StatelessWidget {
  const KioskPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = Colors.white,
    this.tinted = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;

  /// true면 흰 바탕 대신 매장 색을 옅게 푼 바탕.
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final tone = cafeTone(context);
    // 검정 테두리와 딱딱한 그림자(앱 전체의 힙한 카드 모양).
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: PracticePalette.of(context).shadow,
      ),
      child: Material(
        color: tinted ? tone.fill : color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: PracticePalette.of(context).isClassic
              ? BorderSide(color: tone.border, width: 1.3)
              : const BorderSide(color: ToneColors.ink, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// 카페 로고 자리.
///
/// `assets/brand/<카페 id>.png`(paik / mega / compose) 이미지가 있으면 그 이미지를,
/// 없으면 그 카페의 글자 표시([CafeBrand.mark])를 동그라미 안에 보여 준다.
/// 로고는 각 회사의 상표라 앱에 넣어 두지 않았다.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, required this.brand, this.size = 56});

  final CafeBrand brand;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/brand/${brand.id}.png',
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: brand.onBrand,
          ),
          child: Text(
            brand.mark,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: size * 0.5,
              fontWeight: FontWeight.w900,
              color: brand.brandColor,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}
