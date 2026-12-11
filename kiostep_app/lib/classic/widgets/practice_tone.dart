import 'package:material_ui/material_ui.dart';

import 'notebook_paper.dart';

/// 연습·미션과 결과 화면의 공통 색상.
class ToneColors {
  const ToneColors(this.accent, this.fill, this.border);

  /// 동그란 단추·아이콘·강조 글자 색.
  final Color accent;

  /// 카드 바탕.
  final Color fill;

  /// 카드 테두리.
  final Color border;

  /// 단계 안내.
  static const practice = ToneColors(
    NotebookPaper.pen,
    Color(0xFFE8F0FC),
    Color(0xFF9DB5D5),
  );

  /// 미션 목표와 힌트.
  static const mission = ToneColors(
    Color(0xFF6C4600),
    Color(0xFFFFF4CE),
    Color(0xFFD8B552),
  );

  /// 실패·다시 해 보기(벽돌색). 빨강보다 부드럽게.
  static const retry = ToneColors(
    Color(0xFF9A4A3C),
    Color(0xFFF6E5E0),
    Color(0xFFDDB5AB),
  );

  /// 크레딧(꿀색).
  static const credit = ToneColors(
    Color(0xFF8A6A1F),
    Color(0xFFF8EED3),
    Color(0xFFE2CF9E),
  );

  /// 키오스크 고유색([accent], 매장·회사 색)은 그대로 두고, 카드 바탕과 테두리만
  /// 그 색을 옅게 풀어 만든다.
  factory ToneColors.brand(Color accent) => ToneColors(
    accent,
    Color.lerp(Colors.white, accent, .08)!,
    Color.lerp(Colors.white, accent, .32)!,
  );

  static const paper = NotebookPaper.paper;
  static const ink = NotebookPaper.ink;
  static const mutedInk = NotebookPaper.mutedInk;
  static const radius = 16.0;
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
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ToneColors.radius),
      side: BorderSide(color: tone.border),
    );
    return Material(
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

class ToneSticker extends StatelessWidget {
  const ToneSticker.mission({super.key, this.size = 56})
    : icon = Icons.assignment_turned_in_outlined,
      color = ToneColors.mission;
  const ToneSticker.practice({super.key, this.size = 56})
    : icon = Icons.touch_app,
      color = ToneColors.practice;

  final IconData icon;
  final ToneColors color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: color.accent);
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
      border: Border.all(color: tone.border),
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
                fontWeight: FontWeight.w700,
                color: tone.accent,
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ToneColors.radius),
      ),
      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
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
    return Dialog(
      backgroundColor: ToneColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 520),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: NotebookPaper.rule),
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
