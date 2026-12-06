import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../widgets/notebook_page.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import '../../core/voice_service.dart';

/// 글씨 크기, 음성 안내 켜기/끄기, 음성 안내의 소리 크기와 말 빠르기.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// 바꾼 소리로 한 문장을 읽어 준다. 음성 안내가 꺼져 있어도 들어 볼 수 있다.
  static void _preview() => voice.speak('이 소리와 빠르기로 안내해 드려요.');

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    return NotebookTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('설정')),
        body: SafeArea(
          child: NotebookScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: NotebookHeading('글씨 크기', fontSize: 26),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, scale) in AppSettings.textScaleOptions)
                      Semantics(
                        selected: settings.textScale == scale,
                        child: OutlinedButton(
                          style: NotebookTheme.outlined().copyWith(
                            backgroundColor: WidgetStatePropertyAll(
                              settings.textScale == scale
                                  ? NotebookPaper.pen
                                  : Colors.white,
                            ),
                            foregroundColor: WidgetStatePropertyAll(
                              settings.textScale == scale
                                  ? Colors.white
                                  : NotebookPaper.ink,
                            ),
                          ),
                          onPressed: () => settings.setTextScale(scale),
                          child: Text(label),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: NotebookHeading('음성 안내', fontSize: 26),
                ),
                const SizedBox(height: 10),
                NotebookCard(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '안내 읽어 주기',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text('화면이 바뀔 때 안내를 읽어 줍니다'),
                    value: settings.voiceGuideEnabled,
                    onChanged: settings.setVoiceGuideEnabled,
                  ),
                ),
                const SizedBox(height: 8),
                // 동그란 손잡이를 누른 채 옆으로 밀어서 맞춘다. 손을 떼면 바뀐 소리로 한 번 읽어 준다.
                _VoiceSlider(
                  title: '소리 크기',
                  low: '작게',
                  high: '크게',
                  lowIcon: Icons.volume_down,
                  highIcon: Icons.volume_up,
                  value: settings.voiceVolume,
                  min: 0.1,
                  max: 1.0,
                  steps: 9,
                  valueText: '${(settings.voiceVolume * 100).round()}%',
                  onChanged: (v) {
                    settings.setVoiceVolume(v);
                    voice.configure(volume: v);
                  },
                  onChangeEnd: (_) => _preview(),
                ),
                const SizedBox(height: 12),
                _VoiceSlider(
                  title: '말 빠르기',
                  low: '천천히',
                  high: '빠르게',
                  lowIcon: Icons.directions_walk,
                  highIcon: Icons.directions_run,
                  value: settings.voiceRate,
                  min: AppSettings.minVoiceRate,
                  max: AppSettings.maxVoiceRate,
                  steps: 10,
                  valueText: _rateText(settings.voiceRate),
                  onChanged: (v) {
                    settings.setVoiceRate(v);
                    voice.configure(rate: v);
                  },
                  onChangeEnd: (_) => _preview(),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _preview,
                  icon: const Icon(Icons.play_arrow, size: 30),
                  label: const Text('들어 보기'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _rateText(double rate) {
    if (rate < 0.35) return '천천히';
    if (rate <= 0.5) return '보통';
    return '빠르게';
  }
}

/// 누른 채 옆으로 밀어서 맞추는 조절 막대 한 줄. 양 끝에 무엇이 작고 큰지 적어 둔다.
class _VoiceSlider extends StatelessWidget {
  const _VoiceSlider({
    required this.title,
    required this.low,
    required this.high,
    required this.lowIcon,
    required this.highIcon,
    required this.value,
    required this.min,
    required this.max,
    required this.steps,
    required this.valueText,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String title;
  final String low;
  final String high;
  final IconData lowIcon;
  final IconData highIcon;
  final double value;
  final double min;
  final double max;

  /// 막대를 몇 칸으로 나눌지. 칸마다 걸려서 맞추기 쉽다.
  final int steps;

  /// 지금 값(예: 80%, 보통).
  final String valueText;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: NotebookTheme.radius,
        border: Border.all(color: NotebookPaper.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
              Text(
                valueText,
                style: theme.textTheme.titleLarge?.copyWith(color: primary),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 10,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 16),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 28),
            ),
            child: Slider(
              value: value.clamp(min, max).toDouble(),
              min: min,
              max: max,
              divisions: steps,
              label: valueText,
              semanticFormatterCallback: (_) => '$title $valueText',
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(lowIcon, size: 26, color: NotebookPaper.mutedInk),
                  const SizedBox(width: 4),
                  Text(low, style: theme.textTheme.bodyMedium),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(high, style: theme.textTheme.bodyMedium),
                  const SizedBox(width: 4),
                  Icon(highIcon, size: 26, color: NotebookPaper.mutedInk),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
