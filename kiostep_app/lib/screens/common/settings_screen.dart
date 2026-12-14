import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/screens/common/settings_screen.dart' as classic;

import '../../core/app_settings.dart';
import '../../core/voice_service.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import '../../widgets/stat_widgets.dart' show RecordText, statGreen;

const _heading = TextStyle(
  fontSize: 22,
  height: 1.25,
  fontWeight: FontWeight.w800,
  color: NotebookPaper.ink,
);
const _detail = TextStyle(
  fontSize: 17,
  height: 1.35,
  color: NotebookPaper.mutedInk,
);
const _feedback = Duration(milliseconds: 160);
const _sample = '이 소리와 빠르기로 안내해 드려요.';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Timer? _previewTimer;
  int _voiceRequest = 0;
  bool _samplePlaying = false;
  Future<void> _audioReady = Future.value();

  // 설정은 즉시 적용하고, 미리 듣기만 마지막 조작까지 잠시 모은다.
  void _applyVoice(AppSettings settings, {required bool preview}) {
    _previewTimer?.cancel();
    final request = ++_voiceRequest;
    final stopSample = _samplePlaying;
    _samplePlaying = false;
    _audioReady = _audioReady.then((_) async {
      if (stopSample) await voice.stop();
      if (request == _voiceRequest) {
        await voice.configure(
          volume: settings.voiceVolume,
          rate: settings.voiceRate,
        );
      }
    });
    if (!preview) return;
    _previewTimer = Timer(_feedback, () async {
      await _audioReady;
      if (!mounted ||
          request != _voiceRequest ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      _samplePlaying = true;
      try {
        await voice.speak(_sample);
      } finally {
        if (request == _voiceRequest) _samplePlaying = false;
      }
    });
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    if (_samplePlaying) unawaited(voice.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.SettingsScreen();
    return NotebookTheme(
      child: Scaffold(
        backgroundColor: NotebookPaper.paper,
        appBar: AppBar(
          leading: Navigator.canPop(context)
              ? Center(
                  child: BackButton(
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      visualDensity: VisualDensity.standard,
                    ),
                  ),
                )
              : null,
          title: const Text('환경설정'),
        ),
        body: SafeArea(child: LayoutBuilder(builder: _content)),
      ),
    );
  }

  Widget _content(BuildContext context, BoxConstraints area) {
    final settings = AppSettingsScope.of(context);
    void preview() => _applyVoice(settings, preview: true);
    final compact =
        area.maxHeight < MediaQuery.textScalerOf(context).scale(620);
    final margin = compact ? 12.0 : 20.0;
    final gap = compact ? 8.0 : 12.0;
    final rule = Divider(
      height: gap * 2 + 1,
      thickness: 1,
      color: NotebookPaper.rule,
    );
    final sections = Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const RecordText('글씨 크기', style: _heading),
            SizedBox(height: gap),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: compact ? 12 : 16,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE6EFE6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const RecordText(
                '이 크기로 글씨가 보여요.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  height: 1.35,
                  color: statGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(height: gap),
            _SizeChoices(settings),
          ],
        ),
        rule,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              minTileHeight: 48,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              title: Row(
                children: [
                  const Expanded(child: RecordText('음성 안내', style: _heading)),
                  RecordText(
                    settings.voiceGuideEnabled ? '켜짐' : '꺼짐',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: settings.voiceGuideEnabled
                          ? statGreen
                          : NotebookPaper.mutedInk,
                    ),
                  ),
                ],
              ),
              activeTrackColor: statGreen,
              activeThumbColor: Colors.white,
              value: settings.voiceGuideEnabled,
              onChanged: settings.setVoiceGuideEnabled,
            ),
            const RecordText('화면이 바뀔 때 안내를 읽어 줘요.', style: _detail),
          ],
        ),
        rule,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              key: const ValueKey('classic-ui-switch'),
              contentPadding: EdgeInsets.zero,
              minTileHeight: 48,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              title: Row(
                children: [
                  const Expanded(
                    child: RecordText('직관적인 화면', style: _heading),
                  ),
                  RecordText(
                    settings.classicUi ? '직관적' : '새 화면',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: settings.classicUi
                          ? statGreen
                          : NotebookPaper.mutedInk,
                    ),
                  ),
                ],
              ),
              activeTrackColor: statGreen,
              activeThumbColor: Colors.white,
              value: settings.classicUi,
              onChanged: settings.setClassicUi,
            ),
            const RecordText(
              '익숙한 파란 화면으로 바꿔요. 끄면 새 화면으로 돌아가요.',
              style: _detail,
            ),
          ],
        ),
        rule,
        _Adjustment(
          title: '소리 크기',
          low: '작게',
          high: '크게',
          readValue: () => settings.voiceVolume,
          min: .1,
          max: 1,
          steps: 9,
          format: (v) => '${(v * 100).round()}%',
          onChanged: (value) {
            settings.setVoiceVolume(value);
            _applyVoice(settings, preview: false);
          },
          preview: preview,
        ),
        rule,
        _Adjustment(
          title: '말 빠르기',
          low: '천천히',
          high: '빠르게',
          readValue: () => settings.voiceRate,
          min: AppSettings.minVoiceRate,
          max: AppSettings.maxVoiceRate,
          steps: 10,
          format: _rateText,
          describeStep: (v) =>
              '${_rateText(v)}, 11단계 중 ${((v - AppSettings.minVoiceRate) / .05).round() + 1}단계',
          onChanged: (value) {
            settings.setVoiceRate(value);
            _applyVoice(settings, preview: false);
          },
          preview: preview,
        ),
        Padding(
          padding: EdgeInsets.only(top: gap * 1.5),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 56),
              visualDensity: VisualDensity.standard,
            ),
            onPressed: preview,
            icon: const Icon(Icons.play_arrow_rounded, size: 26),
            label: const Text('들어 보기'),
          ),
        ),
      ],
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 656),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: area.maxWidth < 360 ? 14 : 20,
            vertical: margin,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (area.maxHeight - 2 * margin).clamp(
                0,
                double.infinity,
              ),
            ),
            child: sections,
          ),
        ),
      ),
    );
  }

  static String _rateText(double rate) {
    if (rate < .35) return '천천히';
    if (rate <= .5) return '보통';
    return '빠르게';
  }
}

class _SizeChoices extends StatelessWidget {
  const _SizeChoices(this.settings);
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _feedback;
    final buttons = <Widget>[];
    for (final (index, (label, scale))
        in AppSettings.textScaleOptions.indexed) {
      final selected = scale == settings.textScale;
      if (index != 0) buttons.add(const SizedBox(width: 6));
      buttons.add(
        Expanded(
          flex: const [22, 24, 44][index] + (selected ? 9 : 0),
          child: MergeSemantics(
            child: Semantics(
              selected: selected,
              inMutuallyExclusiveGroup: true,
              child: OutlinedButton(
                onPressed: () => settings.setTextScale(scale),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 52),
                  visualDensity: VisualDensity.standard,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 6,
                  ),
                  foregroundColor: selected ? Colors.white : NotebookPaper.ink,
                  backgroundColor: selected
                      ? NotebookPaper.pen
                      : NotebookPaper.paper,
                  side: BorderSide(
                    color: selected
                        ? NotebookPaper.pen
                        : NotebookPaper.mutedInk,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  animationDuration: duration,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (selected) ...[
                      TweenAnimationBuilder<double>(
                        duration: duration,
                        tween: Tween(begin: 0, end: 1),
                        builder: (_, opacity, child) =>
                            Opacity(opacity: opacity, child: child),
                        child: const Icon(Icons.check_rounded, size: 19),
                      ),
                      const SizedBox(width: 3),
                    ],
                    Flexible(
                      child: RecordText(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: const [16.0, 18.0, 20.0][index],
                          fontWeight: FontWeight.w700,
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
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: buttons,
      ),
    );
  }
}

class _Adjustment extends StatelessWidget {
  const _Adjustment({
    required this.title,
    required this.low,
    required this.high,
    required this.readValue,
    required this.min,
    required this.max,
    required this.steps,
    required this.format,
    required this.onChanged,
    required this.preview,
    this.describeStep,
  });
  final String title, low, high;
  final double Function() readValue;
  final double min, max;
  final int steps;
  final String Function(double) format;
  final String Function(double)? describeStep;
  final ValueChanged<double> onChanged;
  final VoidCallback preview;

  @override
  Widget build(BuildContext context) {
    final bounded = readValue().clamp(min, max).toDouble();
    final tick = ((bounded - min) * steps / (max - min)).round();
    // 정수 단계에서 값을 만들어 0.35·0.50의 빠르기 경계 오차를 피한다.
    double at(int index) =>
        ((min + index * (max - min) / steps) * 100).round() / 100;
    void move(int direction) {
      final current = ((readValue() - min) * steps / (max - min)).round();
      final next = (current + direction).clamp(0, steps);
      if (current == next) return;
      onChanged(at(next));
      preview();
    }

    final endWidth = MediaQuery.textScalerOf(context).scale(17) * 3.15;
    Widget endButton(bool increase) {
      final enabled = increase ? tick < steps : tick > 0;
      final label = increase ? high : low;
      return SizedBox(
        width: endWidth < 48 ? 48 : endWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.outlined(
              tooltip: '$title ${increase ? "높이기" : "낮추기"}',
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                visualDensity: VisualDensity.standard,
                foregroundColor: NotebookPaper.ink,
                side: BorderSide(
                  color: enabled ? NotebookPaper.mutedInk : NotebookPaper.rule,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              onPressed: enabled ? () => move(increase ? 1 : -1) : null,
              icon: Icon(increase ? Icons.add : Icons.remove, size: 30),
            ),
            const SizedBox(height: 3),
            ExcludeSemantics(child: RecordText(label, style: _detail)),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: RecordText(title, style: _heading)),
            TweenAnimationBuilder<double>(
              key: ValueKey(format(bounded)),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : _feedback,
              tween: Tween(begin: .8, end: 1),
              builder: (_, opacity, child) =>
                  Opacity(opacity: opacity, child: child),
              child: RecordText(
                format(bounded),
                style: _heading.copyWith(color: NotebookPaper.pen),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            endButton(false),
            Expanded(
              child: SizedBox(
                height: 48,
                child: MergeSemantics(
                  child: Semantics(
                    label: title,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 8,
                        activeTrackColor: NotebookPaper.pen,
                        thumbColor: NotebookPaper.pen,
                        inactiveTrackColor: NotebookPaper.rule,
                        tickMarkShape: SliderTickMarkShape.noTickMark,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 12,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 22,
                        ),
                      ),
                      child: Slider(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        value: bounded,
                        min: min,
                        max: max,
                        divisions: steps,
                        label: format(bounded),
                        semanticFormatterCallback: (v) =>
                            (describeStep ?? format)((v * 100).round() / 100),
                        onChanged: (v) => onChanged(
                          at(((v - min) * steps / (max - min)).round()),
                        ),
                        onChangeEnd: (_) => preview(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            endButton(true),
          ],
        ),
      ],
    );
  }
}
