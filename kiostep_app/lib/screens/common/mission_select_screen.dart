import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/screens/common/mission_select_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../../core/practice_flow.dart';
import '../../data/airport_presets.dart';
import '../../data/cinema_presets.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mock/mock_missions.dart';
import '../../data/models.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import '../../widgets/practice_tone.dart';
import 'mission_brief.dart';
import 'selection_page.dart';
import 'mission_record_list_screen.dart';

/// 미션하기: 업종별 미션 목록 → 미션 설명 → 시작하면 연습 화면 위에 미션 배너가 붙습니다.
class MissionSelectScreen extends StatefulWidget {
  const MissionSelectScreen({
    super.key,
    required this.type,
    required this.startFlow,
    this.repository,
  });

  final BusinessType type;
  final MissionRepository? repository;

  /// 미션을 시작할 때 열 첫 화면 (업종별 연습 화면).
  final WidgetBuilder startFlow;

  @override
  State<MissionSelectScreen> createState() => _MissionSelectScreenState();
}

class _MissionSelectScreenState extends State<MissionSelectScreen> {
  late MissionRepository _repository = widget.repository ?? MissionRepository();
  late List<Mission> _missions;
  Future<List<Mission>>? _presets;

  @override
  void initState() {
    super.initState();
    _loadMissions();
  }

  @override
  void didUpdateWidget(MissionSelectScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _repository = widget.repository ?? MissionRepository();
    }
    if (oldWidget.type != widget.type ||
        oldWidget.repository != widget.repository) {
      _loadMissions();
    }
  }

  void _loadMissions() {
    // 영화관과 공항은 오늘 실제 상영표·출발편(공공데이터)으로 기본 미션을 만든다.
    if (widget.type == BusinessType.cinema ||
        widget.type == BusinessType.airport) {
      _presets = _loadPresets();
    } else {
      _presets = null;
      _missions = MockMissions.of(widget.type);
    }
  }

  Future<List<Mission>> _loadPresets() async {
    if (widget.type == BusinessType.airport) {
      final flights = await _repository.fetchFlights();
      return airportPresetMissions(flights, DateTime.now());
    }
    final (movies, _) = await _repository.fetchMovies();
    return cinemaPresetMissions(movies, DateTime.now());
  }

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
        onStart: () {
          Navigator.of(dialogContext).pop();
          startMission(m);
          Navigator.of(context)
              .push(practiceFlowRoute(widget.startFlow))
              .then((_) {
                endMission();
                if (mounted) setState(_loadMissions);
              });
        },
      ),
    );
  }

  Future<void> _makeNew(BuildContext context) async {
    final waiting = _dialog(
      context,
      (dialogContext) => Dialog(
        backgroundColor: ToneColors.paper,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: NotebookPaper.rule),
        ),
        child: Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
            children: [
              const ToneSticker.mission(size: 52),
              const SizedBox(width: 12),
              if (MediaQuery.disableAnimationsOf(dialogContext))
                Icon(Icons.hourglass_empty, color: ToneColors.mission.accent)
              else
                SizedBox.square(
                  dimension: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: ToneColors.mission.accent,
                  ),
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
      ),
      dismissible: false,
    );
    final mission = await _repository.generateMission(widget.type);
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
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.MissionSelectScreen(type: widget.type, startFlow: widget.startFlow, repository: widget.repository);
    final type = widget.type;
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
                backgroundColor: ToneColors.mission.fill,
                foregroundColor: ToneColors.mission.accent,
                side: BorderSide(color: ToneColors.mission.border),
                minimumSize: const Size(48, 52),
                padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(ToneColors.radius),
                ),
                textStyle: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              icon: ToneDot(
                icon: Icons.add_rounded,
                color: ToneColors.mission.accent,
                size: 34,
              ),
              label: const Text('새 미션 만들기'),
              onPressed: () => _makeNew(context),
            ),
          ),
          const SizedBox(height: 20),
          if (_presets != null)
            FutureBuilder<List<Mission>>(
              future: _presets,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  // 다른 미션 카드와 같은 느낌의 안내 카드.
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ToneCard(
                      tone: ToneColors.mission,
                      child: Row(
                        children: [
                          SizedBox.square(
                            dimension: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: ToneColors.mission.accent,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              type == BusinessType.airport
                                  ? '오늘 출발하는 항공편을 불러오는 중이에요.'
                                  : '최신 상영표를 불러오는 중이에요.',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: ToneColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final missions = snapshot.data;
                if (missions == null || missions.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ToneCard(
                      tone: ToneColors.retry,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              ToneDot(
                                icon: Icons.event_busy_rounded,
                                color: ToneColors.retry.accent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  type == BusinessType.airport
                                      ? '체크인할 수 있는 항공편을 찾지 못했어요.'
                                      : '예매 가능한 영화 회차를 찾지 못했어요.',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    color: ToneColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: ToneColors.retry.accent,
                                backgroundColor: Colors.white,
                                side: BorderSide(color: ToneColors.retry.border),
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                              ),
                              onPressed: () => setState(_loadMissions),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('다시 불러오기'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _rows(missions),
                );
              },
            )
          else
            ..._rows(_missions),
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

  List<Widget> _rows(List<Mission> missions) => [
    for (final mission in missions) ...[
      _MissionRow(mission: mission, onTap: () => _open(context, mission)),
      const SizedBox(height: 12),
    ],
  ];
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
      child: ToneCard(
        tone: ToneColors.mission,
        fill: Colors.white,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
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
                    ToneDot(
                      icon: Icons.arrow_forward_rounded,
                      color: ToneColors.mission.accent,
                      size: 32,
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
    );
  }
}
