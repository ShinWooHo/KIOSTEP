import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../core/voice_service.dart';
import '../../data/cafe_kiosk_layout.dart';

/// 방금 누른 것의 이름을 소리 내어 읽는다(음성 안내를 켰을 때만).
/// 실제 키오스크에는 없는, 눌린 것을 귀로 확인하게 돕는 기능이다.
void sayTap(BuildContext context, String text) {
  if (AppSettingsScope.of(context).voiceGuideEnabled) voice.speakTap(text);
}

/// 카페 화면 위 단계 줄에 쓰는 이름.
const List<String> cafeStepLabels = ['방법', '메뉴', '확인', '결제'];

/// 메뉴 사진 자리. 사진이 없어 이모지를 매장 색 바탕 위에 올린다.
class MenuThumb extends StatelessWidget {
  const MenuThumb({super.key, required this.emoji, this.size = 72});

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: primary.withValues(alpha: 0.10),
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
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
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
    final color = enabled
        ? Theme.of(context).colorScheme.primary
        : Colors.grey.shade400;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? Colors.white : Colors.grey.shade200,
        shape: CircleBorder(side: BorderSide(color: color, width: 2)),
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

/// 흰 바탕에 옅은 그림자가 있는 판. 카페 화면의 카드 모양을 한 곳에서 맞춘다.
class KioskPanel extends StatelessWidget {
  const KioskPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = Colors.white,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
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
