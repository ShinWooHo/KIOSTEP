import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/practice_flow.dart';
import '../core/voice_match.dart';
import '../core/voice_service.dart';
import '../data/mission_models.dart';
import '../data/mission_repository.dart';
import '../data/mission_tracker.dart';
import 'credit_result_box.dart';
import 'kiosk_scaffold.dart';
import 'mission_result_box.dart';
import 'practice_tone.dart';

/// 한 화면 안에서 단계가 차례로 바뀌는 키오스크(패스트푸드·영화관·공항)의 공통 틀.
///
/// 단계마다 [KioskScaffold]를 새로 만들어(단계 번호를 key로 준다) 안내를 다시 읽고,
/// 미션 기록에도 단계가 하나씩 남는다. 뒤로 가기는 앞 단계로 돌아가고(실수로 센다),
/// 끝난 뒤([finished])에는 연습 밖으로 나간다. 마이크로 "뒤로", "처음으로"도 알아듣는다.
mixin StepKiosk<T extends StatefulWidget> on State<T> {
  /// 지금 단계(0부터).
  int step = 0;

  /// 결제·출력이 끝났는지. 끝난 뒤에는 앞 단계로 돌아갈 수 없다.
  bool finished = false;

  /// 맨 위 단계 줄의 이름들. [frame]이 그릴 때 채운다.
  List<String> _stepLabels = const [];

  void goTo(int next) => setState(() => step = next);

  /// 앞 단계로 돌아간다. 카페·기차처럼 뒤로 간 것을 지금 단계의 실수로 센다.
  void goBack() {
    countMistake();
    goTo(step - 1);
  }

  /// 미션 기록에 실수를 하나 남긴다. [stepName]이 없으면 지금 단계.
  /// 미션 성공·실패는 바꾸지 않는다(끝에 고른 것으로 채점한다).
  void countMistake([String? stepName]) {
    final name =
        stepName ?? (step < _stepLabels.length ? _stepLabels[step] : null);
    if (name != null) missionTracker.mistake(name);
  }

  /// 고르거나 누른 것을 소리 내어 알려 준다(음성 안내를 켰을 때만).
  void say(String sentence) {
    if (AppSettingsScope.of(context).voiceGuideEnabled) voice.speakTap(sentence);
  }

  /// 연습을 끝내고 시작했던 화면으로 돌아간다.
  void leave() {
    say('처음으로 돌아가요.');
    exitPracticeFlow(Navigator.of(context));
  }

  /// 단계 하나의 화면.
  /// [labels]는 맨 위 단계 줄의 이름들이고, 지금 단계는 [step]번째다.
  /// [shownLabels]를 주면 단계 줄에는 그것을 보여 주고, 미션 기록에는 [labels]를 남긴다
  /// (예: 공항을 영어로 볼 때도 기록·통계의 단계 이름은 한국어로 같게).
  Widget frame({
    required String brand,
    required IconData icon,
    required Color color,
    Color onColor = Colors.white,
    required List<String> labels,
    List<String>? shownLabels,
    required String guide,
    required Widget body,
    Widget? bottom,
    Future<bool> Function(String heard)? onVoice,
  }) {
    _stepLabels = labels;
    final base = Theme.of(context);
    final theme = base.copyWith(
      colorScheme: base.colorScheme.copyWith(primary: color),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: color,
        foregroundColor: onColor,
        titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(color: onColor),
      ),
      progressIndicatorTheme: base.progressIndicatorTheme.copyWith(color: color),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: base.elevatedButtonTheme.style?.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.disabled) ? null : color,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.disabled) ? null : onColor,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style?.copyWith(
          foregroundColor: WidgetStatePropertyAll(color),
          side: WidgetStatePropertyAll(
            BorderSide(
              color: PracticePalette.of(context).brand(color).border,
              width: 1.5,
            ),
          ),
          backgroundColor: WidgetStatePropertyAll(
            PracticePalette.of(context).brand(color).fill,
          ),
        ),
      ),
    );
    return Theme(
      data: theme,
      child: PopScope(
        canPop: step == 0 && !finished,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (finished) {
            exitPracticeFlow(Navigator.of(context));
          } else {
            goBack();
          }
        },
        child: KioskScaffold(
          key: ValueKey('$brand-$step-$finished'),
          title: brand,
          brand: brand,
          brandIcon: icon,
          guide: guide,
          step: finished ? labels.length + 1 : step + 1,
          totalSteps: labels.length,
          stepLabels: shownLabels ?? labels,
          stepName: shownLabels != null && !finished && step < labels.length
              ? labels[step]
              : null,
          showMic: true,
          onVoice: (heard) async {
            if (onVoice != null && await onVoice(heard)) return true;
            if (!mounted) return false;
            if (VoiceMatch.hasAny(heard, ['처음으로', '그만', '나가'])) {
              leave();
              return true;
            }
            if (!finished && step > 0 && VoiceMatch.hasAny(heard, ['뒤로', '이전'])) {
              say('이전 화면으로 돌아가요.');
              goBack();
              return true;
            }
            return false;
          },
          body: body,
          bottom: bottom,
        ),
      ),
    );
  }
}

/// 끝난 화면 맨 위에 붙는 미션 결과.
///
/// 화면에 나타나는 순간 채점 결과를 서버에 남기고(F-MS01), 크레딧이 걸린 오늘의 미션이면
/// 서버가 [answer]를 정답과 다시 견줘 준 결과까지 보여 준다(F-CR02).
/// 미션 중이 아니면([grade]가 null) 아무것도 그리지 않는다.
class MissionOutcome extends StatefulWidget {
  const MissionOutcome({
    super.key,
    required this.grade,
    required this.okText,
    required this.failText,
    this.answer,
  });

  final MissionGrade? grade;

  /// 한 일을 "값|값|값"으로 적은 글. 서버가 미션의 정답과 견준다.
  final String? answer;
  final String okText;
  final String failText;

  @override
  State<MissionOutcome> createState() => _MissionOutcomeState();
}

class _MissionOutcomeState extends State<MissionOutcome> {
  final Mission? _mission = currentMission.value;
  Future<MissionCredit?>? _saved;

  @override
  void initState() {
    super.initState();
    final mission = _mission;
    final grade = widget.grade;
    if (mission != null && grade != null) {
      _saved = MissionRepository().saveResult(
        mission: mission,
        grade: grade,
        answer: widget.answer,
        steps: missionTracker.finish(wrongSteps: grade.wrongSteps),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final grade = widget.grade;
    if (grade == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MissionResultBox(
          grade: grade,
          okText: widget.okText,
          failText: widget.failText,
        ),
        const SizedBox(height: 12),
        FutureBuilder<MissionCredit?>(
          future: _saved,
          builder: (context, snapshot) {
            final result = snapshot.data;
            if (result == null || result == MissionCredit.none) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: CreditResultBox(
                credit: result,
                amount: _mission?.credit ?? 0,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// 수량·인원을 − + 로 바꾸는 한 줄. 왼쪽에 이름과 작은 설명, 오른쪽에 큰 단추.
class CountRow extends StatelessWidget {
  const CountRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.note,
    this.min = 0,
    this.max = 8,
  });

  final String label;
  final String? note;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final tone = PracticePalette.of(context).brand(primary);
    Widget button(IconData icon, String tip, VoidCallback? onTap) => SizedBox(
      width: 56,
      height: 56,
      child: IconButton(
        tooltip: tip,
        iconSize: 30,
        onPressed: onTap,
        style: IconButton.styleFrom(
          backgroundColor: tone.fill,
          foregroundColor: primary,
          disabledBackgroundColor: const Color(0xFFF1EFEA),
          side: BorderSide(color: tone.border, width: 1.5),
        ),
        icon: Icon(icon),
      ),
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: ToneColors.ink,
                ),
              ),
              if (note != null)
                Text(
                  note!,
                  style: const TextStyle(
                    fontSize: 17,
                    color: ToneColors.mutedInk,
                  ),
                ),
            ],
          ),
        ),
        button(
          Icons.remove,
          '$label 줄이기',
          value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 52,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: primary,
            ),
          ),
        ),
        button(
          Icons.add,
          '$label 늘리기',
          value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

/// 흰 바탕의 둥근 판. 키오스크 화면의 카드 모양을 맞춘다.
/// 그림자 대신 키오스크 고유색을 옅게 푼 얇은 테두리(연습 방식 화면의 카드와 같은 느낌).
class KioskCard extends StatelessWidget {
  const KioskCard({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final VoidCallback? onTap;

  /// 고른 것이면 굵은 색 테두리를 두른다.
  final bool selected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final tone = PracticePalette.of(context).brand(primary);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: PracticePalette.of(context).shadow,
      ),
      child: Material(
        color: selected ? tone.fill : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: selected
              ? BorderSide(
                  color: primary,
                  width: PracticePalette.of(context).isClassic ? 2.5 : 3,
                )
              : BorderSide(
                  color: tone.border,
                  width: PracticePalette.of(context).isClassic ? 1.2 : 2,
                ),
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