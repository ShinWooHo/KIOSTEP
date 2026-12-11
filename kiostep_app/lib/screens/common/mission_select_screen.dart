import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/practice_flow.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mock/mock_missions.dart';
import '../../data/models.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import 'mission_brief.dart';
import 'selection_page.dart';
import 'mission_record_list_screen.dart';

/// 미션하기: 업종별 미션 목록 → 미션 설명 → 시작하면 연습 화면 위에 미션 배너가 붙습니다.
class MissionSelectScreen extends StatefulWidget {
  const MissionSelectScreen({
    super.key,
    required this.type,
    required this.startFlow,
  });

  final BusinessType type;

  /// 미션을 시작할 때 열 첫 화면 (업종별 연습 화면).
  final WidgetBuilder startFlow;

  @override
  State<MissionSelectScreen> createState() => _MissionSelectScreenState();
}

class _MissionSelectScreenState extends State<MissionSelectScreen> {
  /// 이 화면에 보여 줄 미션. 기차 미션은 화면을 열 때와 미션을 하고 돌아올 때 출발역이 바뀐다.
  late List<Mission> _missions = MockMissions.of(widget.type);

  DialogRoute<void> _dialog(
    BuildContext context,
    WidgetBuilder builder, {
    bool dismissible = true,
  }) {
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: dismissible,
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 160),
              curve: Curves.easeOut,
            ),
      builder: (_) => NotebookTheme(child: Builder(builder: builder)),
    );
    Navigator.of(context, rootNavigator: true).push(route);
    return route;
  }

  void _open(BuildContext context, Mission m) {
    _dialog(
      context,
      (dialogContext) => MissionBrief(
        mission: m,
        onPick: (mode) {
          Navigator.of(dialogContext).pop();
          startMission(m, inputMode: mode);
          Navigator.of(context)
              .push(practiceFlowRoute(widget.startFlow))
              .then((_) {
                endMission();
                if (!mounted) return;
                setState(() => _missions = MockMissions.of(widget.type));
              });
        },
      ),
    );
  }

  Future<void> _makeNew(BuildContext context) async {
    final waiting = _dialog(
      context,
      (dialogContext) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        scrollable: true,
        content: Semantics(
          liveRegion: true,
          child: Row(
            children: [
              if (MediaQuery.disableAnimationsOf(dialogContext))
                const Icon(Icons.hourglass_empty, color: AppTheme.missionBrown)
              else
                const SizedBox.square(
                  dimension: 28,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              const SizedBox(width: 16),
              const Expanded(
                child: SelectionText(
                  '새 미션을 만들고 있어요…',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: NotebookPaper.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      dismissible: false,
    );
    final repository = MissionRepository();
    final mission = await repository.generateMission(widget.type);
    // 기다림 창에서 이미 뒤로 갔다면 늦은 응답이 목록이나 새 요청을 닫지 않는다.
    if (!context.mounted || !waiting.isCurrent) return;
    waiting.navigator!.pop();
    if (mission == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '지금은 새 미션을 만들 수 없어요. 목록에서 미션을 골라 주세요.',
            style: TextStyle(fontSize: 20),
          ),
        ),
      );
      return;
    }
    _open(context, mission);
  }

  @override
  Widget build(BuildContext context) {
    final missions = _missions;
    return SelectionPage(
      type: widget.type,
      title: '미션 선택',
      guide: '도전할 미션을 골라\u00a0주세요.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: AppTheme.missionSurface,
                foregroundColor: AppTheme.missionInk,
                side: const BorderSide(color: AppTheme.missionBorder),
                minimumSize: const Size(48, 52),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('새 미션 만들기'),
              onPressed: () => _makeNew(context),
            ),
          ),
          const SizedBox(height: 20),
          for (final mission in missions) ...[
            const Divider(height: 1, color: NotebookPaper.rule),
            _MissionRow(mission: mission, onTap: () => _open(context, mission)),
          ],
          const Divider(height: 1, color: NotebookPaper.rule),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MissionRecordListScreen()),
              ),
              icon: const Icon(Icons.history),
              label: const Text('내 미션 기록 보기'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow({required this.mission, required this.onTap});
  final Mission mission;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final place = mission.placeName;
    return Semantics(
      button: true,
      child: Material(
        color: NotebookPaper.paper,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SelectionText(
                        mission.title,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          height: 1.28,
                          color: NotebookPaper.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right,
                      size: 22,
                      color: AppTheme.missionBrown,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SelectionText(
                  mission.goal,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.4,
                    color: NotebookPaper.mutedInk,
                  ),
                ),
                const SizedBox(height: 10),
                MissionFacts(
                  mission,
                  place:
                      place != null &&
                          !mission.goal.contains(place) &&
                          !mission.title.contains(place)
                      ? place
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
