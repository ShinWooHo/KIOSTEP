import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/models.dart';
import '../../widgets/korean_guide_text.dart';

class PracticeModePanel extends StatelessWidget {
  const PracticeModePanel({
    super.key,
    required this.type,
    required this.onSelect,
  });

  final BusinessType type;
  final ValueChanged<PracticeMode> onSelect;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.background,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final width = math.min(680.0, bounds.maxWidth);
          final margin = width < 360 ? 12.0 : 18.0;
          const gap = 12.0;
          final contentWidth = width - margin * 2;
          final cardWidth = (contentWidth - gap) / 2;
          final scaler = MediaQuery.textScalerOf(context);
          // 제목 네 글자와 양쪽 여백을 확보할 수 없으면 카드를 세로로 놓는다.
          final stacked = width < 344 || cardWidth < scaler.scale(23) * 5.9;
          final sceneHeight = stacked
              ? (bounds.maxHeight * .14).clamp(48.0, 96.0)
              : (bounds.maxHeight * .23).clamp(56.0, 170.0);

          Widget card(PracticeMode mode) => _ModeCard(
            mode: mode,
            stacked: stacked,
            cardWidth: stacked ? contentWidth : cardWidth,
            onTap: () => onSelect(mode),
          );

          return SingleChildScrollView(
            child: Center(
              child: SizedBox(
                width: width,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(margin, 10, margin, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!stacked || bounds.maxHeight >= 550) ...[
                        Image.asset(
                          'assets/illustrations/scenes/${type.name}.webp',
                          height: sceneHeight,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        type.label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.body,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Semantics(
                        header: true,
                        child: const KoreanGuideText(
                          '어떻게 연습할까요?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            height: 1.32,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.heading,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (stacked) ...[
                        card(PracticeMode.practice),
                        const SizedBox(height: gap),
                        card(PracticeMode.mission),
                      ] else
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: card(PracticeMode.practice)),
                              const SizedBox(width: gap),
                              Expanded(child: card(PracticeMode.mission)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.stacked,
    required this.cardWidth,
    required this.onTap,
  });

  final PracticeMode mode;
  final bool stacked;
  final double cardWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final practice = mode == PracticeMode.practice;
    final accent = practice ? AppTheme.practiceGreen : AppTheme.missionBrown;
    final scale = MediaQuery.textScalerOf(context);
    // 한 줄 카드 안에서도 제목 자리가 부족하면 그림 아래에 글을 놓는다.
    final inline = stacked && cardWidth - 138 >= scale.scale(23) * 4;
    final artSize = inline ? 62.0 : (cardWidth * .77).clamp(92.0, 172.0);
    final illustration = Image.asset(
      'assets/illustrations/modes/${mode.name}.webp',
      width: inline ? artSize : double.infinity,
      height: artSize,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    final align = inline ? TextAlign.start : TextAlign.center;
    final title = Text(
      mode.label,
      textAlign: align,
      style: const TextStyle(
        color: AppTheme.heading,
        fontSize: 23,
        height: 1.25,
        fontWeight: FontWeight.w800,
      ),
    );
    final description = Text.rich(
      TextSpan(
        text: mode.description
            .split(' ')
            .map((word) => word.characters.join('\u2060'))
            .join(' '),
        semanticsLabel: mode.description,
      ),
      textAlign: align,
      style: const TextStyle(
        color: AppTheme.body,
        fontSize: 17,
        height: 1.48,
        fontWeight: FontWeight.w500,
      ),
    );
    final arrow = DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
      child: SizedBox.square(
        dimension: inline ? 32 : 40,
        child: Icon(
          Icons.arrow_forward_rounded,
          size: inline ? 20 : 24,
          color: Colors.white,
        ),
      ),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: practice ? AppTheme.practiceBorder : AppTheme.missionBorder,
        width: 1.3,
      ),
    );
    return Semantics(
      key: ValueKey('mode-card-${mode.name}'),
      button: true,
      enabled: true,
      label: '${mode.label}. ${mode.description}',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: ShapeDecoration(
            color: practice
                ? AppTheme.practiceSurface
                : AppTheme.missionSurface,
            shape: shape,
          ),
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: inline ? 14 : 20,
              ),
              child: inline
                  ? Row(
                      children: [
                        illustration,
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              title,
                              const SizedBox(height: 4),
                              description,
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        arrow,
                      ],
                    )
                  : Column(
                      children: [
                        illustration,
                        const SizedBox(height: 16),
                        title,
                        const SizedBox(height: 10),
                        description,
                        const SizedBox(height: 18),
                        if (!stacked) const Spacer(),
                        arrow,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
