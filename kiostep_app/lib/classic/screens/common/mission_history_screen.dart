import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
// 다음 화면은 설정을 보고 모양을 고르는 화면으로 연다(직관적인 화면을 끄면 바로 새 화면이 되게).
import 'package:kiostep_app/screens/common/mission_detail_stats_screen.dart' as screens;

import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/mission_stats.dart';
import 'package:kiostep_app/data/models.dart';

import '../../widgets/notebook_paper.dart';
import '../../widgets/stat_widgets.dart';

import 'package:kiostep_app/screens/common/mission_report_screen.dart';

/// F-MS04 내 미션 기록(어르신용 한 화면).
/// 성공 도장, 처음보다 빨라진 시간, 조금 어려운 단계, 나에게 맞는 방법을 보여 준다.
class MissionHistoryScreen extends StatefulWidget {
  const MissionHistoryScreen({super.key, this.repository});

  /// 테스트에서 가짜 서버를 넣을 때 쓴다. 없으면 진짜 서버.
  final MissionRepository? repository;

  @override
  State<MissionHistoryScreen> createState() => _MissionHistoryScreenState();
}

class _MissionHistoryScreenState extends State<MissionHistoryScreen> {
  final Member? _member = AuthRepository.current;
  late final MissionRepository _repo = widget.repository ?? MissionRepository();

  /// 고른 업종. null이면 전체.
  BusinessType? _type;
  Future<MissionStats?>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final member = _member;
    if (member == null) return;
    setState(() {
      _future = _repo.fetchStats(member.memberId, type: _type);
    });
  }

  void _pick(BusinessType? type) {
    if (type == _type) return;
    _type = type;
    _load();
  }

  // ───────────── 문장 ─────────────

  /// 방식 상자의 제목과 아래 한 줄, 아이콘.
  (String, String, IconData) _modeText(MissionStats s) {
    final voiceStat = s.inputOf(InputMode.voice),
        touchStat = s.inputOf(InputMode.touch);
    final voiceCount = voiceStat?.total ?? 0,
        touchCount = touchStat?.total ?? 0;
    if (voiceCount > 0 && touchCount > 0) {
      return (
        inputComparison(voiceStat!, touchStat!),
        '말로 $voiceCount번 · 버튼으로 $touchCount번 도전',
        Icons.compare_arrows,
      );
    }
    if (voiceCount == 0 && touchCount > 0) {
      return ('말로 하기도 해 보세요', '마이크를 누르고 말하면 돼요', Icons.mic);
    }
    if (touchCount == 0 && voiceCount > 0) {
      return ('버튼으로 하기도 해 보세요', '화면을 눌러서 고르면 돼요', Icons.touch_app);
    }
    return ('입력 방식 기록이 아직 없어요', '두 방식을 사용하면 비교할 수 있어요', Icons.compare_arrows);
  }

  Widget _message(String text, {bool retry = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          RecordText(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.4,
              color: NotebookPaper.ink,
            ),
          ),
          if (retry) ...[
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: _load,
              child: const RecordText('다시 불러오기'),
            ),
          ],
        ],
      ),
    );
  }

  String _stepTitle(MissionStats stats) {
    if (_type == null) return '어려운 단계는 업종을 선택하면 확인할 수 있어요';
    final hard = stats.hardestStep;
    if (hard != null) return '${hard.name} 단계가 조금 어려워요';
    return stats.steps.isEmpty ? '단계별 기록이 아직 없어요' : '기록된 단계에서 실수가 없었어요';
  }

  String _summary(MissionStats stats, RecentMissionTimes times) {
    final (mode, note, _) = _modeText(stats);
    return [
      '${stats.total}번 중 ${stats.success}번 성공했어요.',
      if (stats.total > 0) times.spoken,
      if (stats.total > 0) ...[_stepTitle(stats), mode, note],
    ].join(' ');
  }

  Widget _counts(MissionStats stats) {
    Widget count(String label, int n, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RecordText(
            label,
            style: const TextStyle(fontSize: 17, color: statMuted),
          ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$n\u2060',
                  semanticsLabel: '$n',
                  style: const TextStyle(fontSize: 39),
                ),
                const TextSpan(text: '회', style: TextStyle(fontSize: 21)),
              ],
            ),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              height: 1.24,
              color: color,
            ),
          ),
        ],
      ),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          count('도전 횟수', stats.total, NotebookPaper.ink),
          const VerticalDivider(
            width: 32,
            thickness: 1,
            color: NotebookPaper.rule,
          ),
          count('성공 횟수', stats.success, statGreen),
        ],
      ),
    );
  }

  Widget _stamps(List<MissionAttempt> recent) {
    return StatSection(
      title: '최근 미션 도장',
      note: '최근 ${recent.length}번',
      child: recent.isEmpty
          ? const RecordText('아직 표시할 도장이 없어요.')
          : LayoutBuilder(
              builder: (context, box) {
                final scaler = MediaQuery.textScalerOf(context);
                final diameter = box.maxWidth < 325 ? 36.0 : 40.0;
                final cell = math.max(diameter, scaler.scale(36));
                final gap = math.max(4.0, diameter + 12 - cell);
                final preferred = math.max(cell + gap, scaler.scale(50));
                final columns = ((box.maxWidth + gap) / preferred)
                    .floor()
                    .clamp(1, 5);
                // 짧은 기록은 한 묶음으로, 다섯 개부터는 같은 폭의 열로 배치한다.
                final compact = recent.length < 5;
                final slots = math.min(columns, recent.length);
                final width = compact
                    ? math.min(box.maxWidth, slots * cell + (slots - 1) * gap)
                    : box.maxWidth;
                final slotWidth = (width - (slots - 1) * gap) / slots;
                return Align(
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: width,
                    child: Wrap(
                      spacing: gap,
                      runSpacing: 10,
                      children: [
                        for (final (index, attempt) in recent.indexed)
                          SizedBox(
                            width: slotWidth,
                            child: _ResultStamp(
                              key: ValueKey((
                                attempt.date,
                                index,
                                attempt.success,
                              )),
                              index: index,
                              success: attempt.success,
                              diameter: diameter,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _advice(MissionStats s) {
    final hard = _type == null ? null : s.hardestStep;
    final (title, sub, icon) = _modeText(s);
    Widget item(IconData icon, String title, String? text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(icon, size: 23, color: statGreen),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RecordText(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              if (text != null)
                RecordText(
                  text,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.4,
                    color: statMuted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    return StatSection(
      title: '나에게 맞는 연습',
      color: const Color(0xFFE8F0FA),
      child: Column(
        children: [
          item(
            Icons.layers_outlined,
            _stepTitle(s),
            hard == null
                ? null
                : '실수 ${hard.mistakes}번 · 평균 ${hard.avgSec.toStringAsFixed(1)}초',
          ),
          const Divider(height: 24, color: Color(0xFFC5D5C9)),
          item(icon, title, sub),
        ],
      ),
    );
  }

  void _showDetails() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          screens.MissionDetailStatsScreen(type: _type, repository: widget.repository),
    ),
  );

  /// 통계를 PDF 보고서로 만들어 카카오톡 등으로 보내는 화면.
  void _showReport() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => MissionReportScreen(repository: widget.repository),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final member = _member;
    final guide = member == null
        ? '로그인하면 미션 기록이 남아요.'
        : '${member.name} 님의 미션 통계예요.';
    return RecordPage(
      title: '미션 통계',
      guide: guide,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: member == null
            ? _message('로그인 없이 둘러보는 중이에요.\n로그인하고 미션을 하면\n여기에 기록이 쌓여요.')
            : FutureBuilder<MissionStats?>(
                future: _future,
                builder: (context, snapshot) {
                  final loaded =
                      snapshot.connectionState == ConnectionState.done;
                  final s = loaded ? snapshot.data : null;
                  final times = RecentMissionTimes(s?.recent ?? const []);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          RecordFilter(
                            value: _type,
                            includeAll: true,
                            onChanged: _pick,
                          ),
                          if (s != null)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                minimumSize: const Size(48, 48),
                              ),
                              icon: const Icon(
                                Icons.volume_up_outlined,
                                size: 22,
                              ),
                              label: const RecordText('읽어 주기'),
                              onPressed: () => voice.speak(_summary(s, times)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (!loaded)
                        const Center(child: CircularProgressIndicator())
                      else if (s == null)
                        _message('기록을 불러오지 못했어요.\n잠시 후 다시 눌러 주세요.', retry: true)
                      else ...[
                        RecordText(
                          '${member.name} 님의 연습 결과',
                          style: const TextStyle(
                            fontSize: 17,
                            color: statMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _counts(s),
                        const Divider(height: 34, color: NotebookPaper.rule),
                        if (s.total == 0)
                          _message('아직 도전한 미션이 없어요.\n미션을 하나 골라 시작해 보세요.')
                        else ...[
                          _stamps(times.attempts),
                          const Divider(height: 32, color: NotebookPaper.rule),
                          SuccessTimeSection(times),
                          const SizedBox(height: 22),
                          _advice(s),
                        ],
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          onPressed: _showDetails,
                          icon: const Icon(Icons.bar_chart),
                          label: const RecordText('자세한 통계 보기'),
                        ),
                        if (s.total > 0) ...[
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _showReport,
                            icon: const Icon(Icons.send),
                            label: const RecordText('카카오톡으로 보내기'),
                          ),
                        ],
                      ],
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _ResultStamp extends StatelessWidget {
  const _ResultStamp({
    super.key,
    required this.index,
    required this.success,
    required this.diameter,
  });
  final int index;
  final bool success;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final color = success ? statGreen : statOrange;
    final label = success ? '성공' : '실패';
    final stamp = Container(
      width: diameter,
      height: diameter,
      padding: const EdgeInsets.all(2.3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: success ? const Color(0xFFEAF2E8) : const Color(0xFFF8EDE3),
        border: Border.all(color: color, width: success ? 1.8 : 1.5),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: success ? Border.all(color: color) : null,
        ),
        child: Icon(
          success ? Icons.check_rounded : Icons.remove_rounded,
          color: color,
          size: diameter * .62,
        ),
      ),
    );
    return Semantics(
      label: '${index + 1}번째 도전, $label',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (success && !MediaQuery.disableAnimationsOf(context))
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 1.12, end: 1),
              duration: const Duration(milliseconds: 170),
              curve: Curves.easeOut,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: stamp,
            )
          else
            stamp,
          const SizedBox(height: 3),
          RecordText(
            label,
            style: TextStyle(
              fontSize: 17,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
