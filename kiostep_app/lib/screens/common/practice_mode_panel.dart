import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../widgets/notebook_paper.dart';

const _placeStyle = TextStyle(
  fontSize: 27,
  height: 1.25,
  fontWeight: FontWeight.w800,
  color: NotebookPaper.ink,
);
const _questionStyle = TextStyle(
  fontSize: 23,
  height: 1.3,
  fontWeight: FontWeight.w600,
  color: NotebookPaper.mutedInk,
);
const _titleStyle = TextStyle(
  fontSize: 23,
  height: 1.38,
  fontWeight: FontWeight.w800,
  color: NotebookPaper.ink,
);
const _descriptionStyle = TextStyle(
  fontSize: 17,
  height: 1.38,
  fontWeight: FontWeight.w500,
  color: NotebookPaper.mutedInk,
);
const _question = '어떻게 연습할까요?';

String _description(PracticeMode mode) =>
    mode == PracticeMode.practice ? '안내를 따라 천천히 익혀요.' : '주어진 목표를 스스로 해내요.';

// 짧은 한글 어절 단위로 줄을 바꾼다. 측정과 실제 텍스트에 같은 Span을 쓴다.
TextSpan _words(String text, TextStyle style) => TextSpan(
  text: text.split(' ').map((word) => word.characters.join('\u2060')).join(' '),
  semanticsLabel: text,
  style: style,
);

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
      color: NotebookPaper.paper,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math.min(760.0, box.maxWidth);
          final compact = box.maxHeight < 520;
          final margin = width < 360 ? 10.0 : 18.0;
          final headingMargin = margin;
          final gutter = width < 360 ? 8.0 : 14.0;
          final innerX = width < 360 ? 6.0 : 12.0;
          final textWidth = (width - margin * 2 - gutter) / 2 - innerX * 2 - 2;
          final gap = compact ? 3.5 : 10.0;
          final innerY = compact ? 6.0 : 14.0;
          final arrowSize = compact ? 30.0 : 36.0;
          final scaler = MediaQuery.textScalerOf(context);

          double textHeight(TextSpan span, double maxWidth) {
            final painter = TextPainter(
              text: TextSpan(
                style: DefaultTextStyle.of(context).style,
                children: [span],
              ),
              textDirection: Directionality.of(context),
              textScaler: scaler,
              locale: Localizations.maybeLocaleOf(context),
            )..layout(maxWidth: math.max(1, maxWidth));
            final h = painter.height.ceilToDouble();
            painter.dispose();
            return h;
          }

          final titleHeight = PracticeMode.values
              .map((m) => textHeight(_words(m.label, _titleStyle), textWidth))
              .reduce(math.max);
          final descriptionHeight = PracticeMode.values
              .map(
                (m) => textHeight(
                  _words(_description(m), _descriptionStyle),
                  textWidth,
                ),
              )
              .reduce(math.max);
          final headingHeight =
              textHeight(
                _words(type.label, _placeStyle),
                width - 2 * headingMargin,
              ) +
              textHeight(
                _words(_question, _questionStyle),
                width - 2 * headingMargin,
              );
          final cardBase =
              2 +
              innerY * 2 +
              titleHeight +
              descriptionHeight +
              arrowSize +
              gap * 3;
          // 본문에는 이미 SafeArea, 상단 바, 광고를 제외한 실제 높이가 들어온다.
          final nonArtHeight = headingHeight + gap * 5 + cardBase;
          final height = math.max(box.maxHeight, nonArtHeight + 54);
          final artBudget = height - nonArtHeight;
          final preferredSticker = (height * .14).clamp(54.0, 112.0);
          final sceneHeight = math.min(
            width / 3,
            math.max(28.0, artBudget - preferredSticker),
          );
          final cardHeight = height - headingHeight - gap * 5 - sceneHeight;
          final stickerHeight = math.min(
            cardHeight * .34,
            math.min(120.0, cardHeight - cardBase),
          );

          final content = SizedBox(
            width: width,
            height: height,
            child: Padding(
              padding: EdgeInsets.only(bottom: gap * 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: sceneHeight,
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(type),
                      tween: Tween(
                        begin: MediaQuery.disableAnimationsOf(context)
                            ? 1.0
                            : 0.0,
                        end: 1.0,
                      ),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      builder: (_, value, child) =>
                          Opacity(opacity: value, child: child),
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            Colors.white,
                            Colors.transparent,
                          ],
                          stops: [0, .87, 1],
                        ).createShader(bounds),
                        child: Image.asset(
                          'assets/illustrations/scenes/${type.name}.webp',
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: gap),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: headingMargin),
                    child: Column(
                      children: [
                        Text.rich(
                          _words(type.label, _placeStyle),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: gap * .5),
                        Semantics(
                          header: true,
                          child: Text.rich(
                            _words(_question, _questionStyle),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: gap * 1.5),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: margin),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final mode in PracticeMode.values) ...[
                            if (mode != PracticeMode.values.first)
                              SizedBox(width: gutter),
                            Expanded(
                              child: _ModeCard(
                                mode: mode,
                                onTap: () => onSelect(mode),
                                padding: EdgeInsets.symmetric(
                                  horizontal: innerX,
                                  vertical: innerY,
                                ),
                                titleHeight: titleHeight,
                                descriptionHeight: descriptionHeight,
                                stickerHeight: stickerHeight,
                                arrowSize: arrowSize,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          // 읽을 수 있는 텍스트 자체가 남은 높이를 넘는 극단적인 환경만 스크롤한다.
          return Align(
            alignment: Alignment.topCenter,
            child: height > box.maxHeight
                ? SingleChildScrollView(child: content)
                : content,
          );
        },
      ),
    );
  }
}

class _ModeCard extends StatefulWidget {
  const _ModeCard({
    required this.mode,
    required this.onTap,
    required this.padding,
    required this.titleHeight,
    required this.descriptionHeight,
    required this.stickerHeight,
    required this.arrowSize,
  });
  final PracticeMode mode;
  final VoidCallback onTap;
  final EdgeInsets padding;
  final double titleHeight, descriptionHeight, stickerHeight, arrowSize;

  @override
  State<_ModeCard> createState() => _ModeCardState();
}

class _ModeCardState extends State<_ModeCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final practice = mode == PracticeMode.practice;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final duration = reduce ? Duration.zero : const Duration(milliseconds: 150);
    final accent = practice ? const Color(0xFF111111) : const Color(0xFFD9480F);
    final fill = practice ? const Color(0xFFDDF5E8) : const Color(0xFFFFE6DA);
    final description = _description(mode);
    return Semantics(
      key: ValueKey('mode-card-${mode.name}'),
      button: true,
      enabled: true,
      label: '${mode.label}. $description',
      onTap: widget.onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: _pressed
              ? Color.alphaBlend(accent.withValues(alpha: .10), fill)
              : fill,
          borderRadius: BorderRadius.circular(12),
          // 누르면 딱딱한 그림자가 사라져 눌린 느낌을 준다.
          boxShadow: _pressed
              ? const []
              : const [
                  BoxShadow(color: Color(0xFF111111), offset: Offset(4, 4)),
                ],
        ),
        // 테두리는 위에 덧그려서 누르는 범위가 줄지 않게 한다.
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF111111), width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            splashFactory: reduce ? NoSplash.splashFactory : null,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: widget.padding,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: widget.stickerHeight,
                    child: Image.asset(
                      'assets/illustrations/modes/${mode.name}.webp',
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                  SizedBox(
                    height: widget.titleHeight,
                    child: Center(
                      child: Text.rich(
                        _words(mode.label, _titleStyle),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: widget.descriptionHeight,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Text.rich(
                        _words(description, _descriptionStyle),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  Center(
                    child: AnimatedSlide(
                      duration: duration,
                      offset: _pressed && !reduce
                          ? Offset(3 / widget.arrowSize, 0)
                          : Offset.zero,
                      child: Container(
                        width: widget.arrowSize,
                        height: widget.arrowSize,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          size: 22,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
