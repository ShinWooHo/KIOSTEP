import 'package:material_ui/material_ui.dart';

import '../classic/widgets/notebook_paper.dart' as classic_paper;
import '../classic/widgets/practice_tone.dart' as blue;
import '../core/app_settings.dart';
import 'notebook_paper.dart';

/// 연습 방식 고르기 화면(수채화 그림, 크림색 종이, 세이지·피치 카드)과 같은 톤.
/// 연습을 돕는 겉 부분(단계 줄, 안내 줄, 미션 배너, 힌트, 결과 상자, 미션 목록)이 함께 쓴다.
/// 키오스크 화면 자체(실제 기계를 흉내 낸 부분)는 바꾸지 않는다.
class ToneColors {
  const ToneColors(this.accent, this.fill, this.border);

  /// 동그란 단추·아이콘·강조 글자 색.
  final Color accent;

  /// 카드 바탕.
  final Color fill;

  /// 카드 테두리.
  final Color border;

  /// 연습하기 · 성공 · 도우미 안내(세이지).
  static const practice = ToneColors(
    Color(0xFF111111),
    Color(0xFFDDF5E8),
    Color(0xFF111111),
  );

  /// 미션하기(피치).
  static const mission = ToneColors(
    Color(0xFFD9480F),
    Color(0xFFFFE6DA),
    Color(0xFF111111),
  );

  /// 실패·다시 해 보기(벽돌색). 빨강보다 부드럽게.
  static const retry = ToneColors(
    Color(0xFFE5484D),
    Color(0xFFFFE5E6),
    Color(0xFF111111),
  );

  /// 크레딧(꿀색).
  static const credit = ToneColors(
    Color(0xFF6D4AFF),
    Color(0xFFECE6FF),
    Color(0xFF111111),
  );

  /// 키오스크 고유색([accent], 매장·회사 색)은 그대로 두고, 카드 바탕과 테두리만
  /// 그 색을 옅게 풀어 만든다. 연습 방식 화면의 세이지·피치 카드와 같은 느낌.
  factory ToneColors.brand(Color accent) => ToneColors(
    accent,
    Color.lerp(Colors.white, accent, .06)!,
    const Color(0xFF111111),
  );

  static const paper = NotebookPaper.paper;
  static const ink = NotebookPaper.ink;
  static const mutedInk = NotebookPaper.mutedInk;
  static const radius = 16.0;

  /// 힙한 느낌의 딱 떨어지는 그림자(번지지 않음).
  static const hardShadow = [
    BoxShadow(color: Color(0xFF111111), offset: Offset(3, 3)),
  ];
}

/// 같은 연습을 두 화면에서 진행할 때 그 화면의 색과 테두리를 제공한다.
class PracticePalette {
  const PracticePalette._(
    this.isClassic,
    this.practice,
    this.mission,
    this.retry,
    this.credit,
  );
  final bool isClassic;
  final ToneColors practice, mission, retry, credit;

  static const _standard = PracticePalette._(
    false,
    ToneColors.practice,
    ToneColors.mission,
    ToneColors.retry,
    ToneColors.credit,
  );
  static final _blue = PracticePalette._(
    true,
    _tone(blue.ToneColors.practice),
    _tone(blue.ToneColors.mission),
    _tone(blue.ToneColors.retry),
    _tone(blue.ToneColors.credit),
  );
  static ToneColors _tone(blue.ToneColors value) =>
      ToneColors(value.accent, value.fill, value.border);

  static PracticePalette of(BuildContext context) =>
      useClassicUi(context) ? _blue : _standard;

  ToneColors brand(Color color) =>
      isClassic ? _tone(blue.ToneColors.brand(color)) : ToneColors.brand(color);
  List<BoxShadow> get shadow => isClassic ? const [] : ToneColors.hardShadow;
}

/// 둥근 모서리, 옅은 바탕, 얇은 테두리 카드.
class ToneCard extends StatelessWidget {
  const ToneCard({
    super.key,
    required this.tone,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.fill,
  });

  final ToneColors tone;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// 바탕만 다르게(예: 종이색) 할 때.
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final palette = PracticePalette.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ToneColors.radius),
      side: BorderSide(color: tone.border, width: palette.isClassic ? 1 : 2),
    );
    final card = Material(
      color: fill ?? tone.fill,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              splashFactory: MediaQuery.disableAnimationsOf(context)
                  ? NoSplash.splashFactory
                  : null,
              child: Padding(padding: padding, child: child),
            ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ToneColors.radius),
        boxShadow: palette.shadow,
      ),
      child: card,
    );
  }
}

/// 색이 찬 동그라미 안의 흰 아이콘(연습 방식 카드의 화살표 단추와 같은 모양).
class ToneDot extends StatelessWidget {
  const ToneDot({
    super.key,
    required this.icon,
    required this.color,
    this.size = 36,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, size: size * .6, color: Colors.white),
    );
  }
}

/// 그림 스티커(연습하기 공책, 미션하기 클립보드).
class ToneSticker extends StatelessWidget {
  const ToneSticker.mission({super.key, this.size = 56})
    : _mission = true;
  const ToneSticker.practice({super.key, this.size = 56})
    : _mission = false;

  final bool _mission;
  String get asset => _mission
      ? 'assets/illustrations/modes/mission.webp'
      : 'assets/illustrations/modes/practice.webp';
  final double size;

  @override
  Widget build(BuildContext context) {
    if (useClassicUi(context)) {
      return _mission
          ? blue.ToneSticker.mission(size: size)
          : blue.ToneSticker.practice(size: size);
    }
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        asset,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    );
  }
}

/// 업종 그림(연습 방식 화면 맨 위의 수채화). 아래쪽이 종이에 스며들듯 흐려진다.
class ToneScene extends StatelessWidget {
  const ToneScene(this.typeName, {super.key, this.height = 140});

  /// BusinessType.name (cafe, train ...).
  final String typeName;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Colors.white, Colors.transparent],
        stops: [0, .8, 1],
      ).createShader(bounds),
      child: Image.asset(
        'assets/illustrations/scenes/$typeName.webp',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    ),
  );
}

/// 작은 이름표(예: '미션 안내', '쉬움 ★').
class TonePill extends StatelessWidget {
  const TonePill(this.text, {super.key, required this.tone, this.icon});

  final String text;
  final ToneColors tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tone.fill,
      border: Border.all(color: tone.border, width: 1.5),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: tone.accent),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: ToneColors.ink,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 꽉 찬 둥근 단추(색은 톤의 강조색).
ButtonStyle toneFilledButton(ToneColors tone, {double height = 56}) =>
    FilledButton.styleFrom(
      backgroundColor: tone.accent,
      foregroundColor: Colors.white,
      minimumSize: Size(0, height),
      shape: const StadiumBorder(
        side: BorderSide(color: Color(0xFF111111), width: 2),
      ),
      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
    );

/// 종이색 바탕의 둥근 안내창. 맨 위에 스티커와 제목, 아래에 [actions].
class ToneDialog extends StatelessWidget {
  const ToneDialog({
    super.key,
    required this.title,
    required this.child,
    this.sticker,
    this.actions = const [],
    this.titleColor = ToneColors.ink,
  });

  final String title;
  final Widget child;
  final Widget? sticker;
  final List<Widget> actions;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    final classic = useClassicUi(context);
    return Dialog(
      backgroundColor: classic ? blue.ToneColors.paper : ToneColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 520),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(classic ? 18 : 24),
        side: classic
            ? const BorderSide(color: classic_paper.NotebookPaper.rule)
            : const BorderSide(color: Color(0xFF111111), width: 2),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (sticker != null) ...[sticker!, const SizedBox(width: 12)],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 26,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 18),
              for (final a in actions) ...[a, const SizedBox(height: 8)],
            ],
          ],
        ),
      ),
    );
  }
}
