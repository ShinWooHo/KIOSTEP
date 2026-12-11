import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/mission_models.dart';
import '../../widgets/input_mode_buttons.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/stat_widgets.dart' show tookText;
import 'selection_page.dart';

class MissionFacts extends StatelessWidget {
  const MissionFacts(
    this.mission, {
    super.key,
    this.showHints = false,
    this.place,
  });
  final Mission mission;
  final bool showHints;
  final String? place;

  @override
  Widget build(BuildContext context) {
    final level = mission.level;
    final (fill, ink) = switch (level) {
      MissionLevel.easy => (AppTheme.practiceSurface, AppTheme.practiceGreen),
      MissionLevel.normal => (const Color(0xFFE8ECF5), NotebookPaper.pen),
      MissionLevel.hard => (AppTheme.missionSurface, AppTheme.missionInk),
    };
    const secondary = TextStyle(fontSize: 16, color: NotebookPaper.mutedInk);
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            child: Text(
              '${level.label} ${'★' * level.stars}',
              semanticsLabel: '난이도 ${level.label}, 별 ${level.stars}개',
              style: TextStyle(
                color: ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (place case final name?) Text(name, style: secondary),
        if (mission.timeLimitSec case final seconds?)
          Text('제한 시간 ${tookText(seconds)}', style: secondary)
        else if (showHints)
          const Text('제한 시간 없음', style: secondary),
        if (showHints && mission.hints.isNotEmpty)
          Text('힌트 ${mission.hints.length}개', style: secondary),
      ],
    );
  }
}

class MissionBrief extends StatelessWidget {
  const MissionBrief({super.key, required this.mission, required this.onPick});
  final Mission mission;
  final ValueChanged<InputMode> onPick;

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(fontSize: 18, height: 1.4, color: NotebookPaper.ink);
    const label = TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w700,
      color: AppTheme.missionInk,
    );
    final story = mission.story?.trim();
    final narrow =
        MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(300);
    final place = mission.placeName;
    final steps = mission.steps
        .where((step) => step.trim().isNotEmpty)
        .toList();
    return Dialog(
      backgroundColor: NotebookPaper.paper,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      constraints: const BoxConstraints(maxWidth: 540),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          narrow ? 14 : 20,
          12,
          narrow ? 14 : 20,
          12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(child: Text('미션 안내', style: label)),
                IconButton(
                  tooltip: '미션 안내 닫기',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                ),
              ],
            ),
            Semantics(
              header: true,
              child: SelectionText(
                mission.title,
                style: const TextStyle(
                  color: NotebookPaper.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 26,
                  height: 1.25,
                ),
              ),
            ),
            if (place != null && !mission.title.contains(place)) ...[
              const SizedBox(height: 6),
              Text(
                place,
                style: const TextStyle(
                  fontSize: 17,
                  color: NotebookPaper.mutedInk,
                ),
              ),
            ],
            const SizedBox(height: 14),
            MissionFacts(mission, showHints: true),
            const Divider(height: 30, thickness: 1, color: NotebookPaper.rule),
            if (story != null && story.isNotEmpty) ...[
              const Text('상황', style: label),
              const SizedBox(height: 4),
              SelectionText(story, style: body),
              const SizedBox(height: 16),
            ],
            const Text('미션 목표', style: label),
            const SizedBox(height: 6),
            if (steps.isNotEmpty && !steps.contains(mission.goal)) ...[
              SelectionText(mission.goal, style: body),
              const SizedBox(height: 6),
            ],
            for (final step in steps.isEmpty ? [mission.goal] : steps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(
                        Icons.check_circle_outline,
                        size: 22,
                        color: AppTheme.missionBrown,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SelectionText(
                        step,
                        style: body.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 30, thickness: 1, color: NotebookPaper.rule),
            InputModeButtons(
              heading: const SelectionText(
                '방법을 고르면 시작해요',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  color: NotebookPaper.ink,
                ),
              ),
              optionBuilder: narrow
                  ? (mode) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(mode.icon, size: 26),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SelectionText(
                                mode.label,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        SelectionText(
                          mode.hint,
                          style: body.copyWith(
                            fontWeight: FontWeight.w400,
                            color: NotebookPaper.mutedInk,
                          ),
                        ),
                      ],
                    )
                  : null,
              onPick: onPick,
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('다른 미션'),
            ),
          ],
        ),
      ),
    );
  }
}
