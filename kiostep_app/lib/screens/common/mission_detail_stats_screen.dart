import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../widgets/notebook_page.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import '../../core/tap_voice.dart';
import '../../data/auth_repository.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mission_stats.dart';
import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/stat_widgets.dart';

/// F-MS04 자세한 통계(가족·선생님·발표용).
/// 업종 하나를 골라 요약 / 단계별 / 실수 / 말 vs 버튼 탭으로 본다.
class MissionDetailStatsScreen extends StatefulWidget {
  const MissionDetailStatsScreen({
    super.key,
    this.type = BusinessType.cafe,
    this.repository,
  });

  /// 처음에 볼 업종.
  final BusinessType type;

  /// 테스트에서 가짜 서버를 넣을 때 쓴다. 없으면 진짜 서버.
  final MissionRepository? repository;

  @override
  State<MissionDetailStatsScreen> createState() =>
      _MissionDetailStatsScreenState();
}

class _MissionDetailStatsScreenState extends State<MissionDetailStatsScreen> {
  static const _voiceColor = NotebookPaper.pen;
  static const _touchColor = statOrange;
  static const _line = NotebookPaper.rule;

  final Member? _member = AuthRepository.current;
  late final MissionRepository _repo = widget.repository ?? MissionRepository();
  late BusinessType _type = widget.type;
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

  void _pick(BusinessType type) {
    if (type == _type) return;
    _type = type;
    _load();
  }

  String _per(int count, int tries) =>
      '${(tries == 0 ? 0 : count / tries).toStringAsFixed(1)}번';

  // ───────────── 공통 ─────────────

  Widget _chips() {
    Widget chip(BusinessType type) {
      final selected = _type == type;
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: const StadiumBorder(),
          backgroundColor: selected ? NotebookPaper.pen : Colors.white,
          foregroundColor: selected ? Colors.white : NotebookPaper.ink,
          side: BorderSide(
            color: selected ? NotebookPaper.pen : _line,
            width: 2,
          ),
          textStyle: TextStyle(
            fontSize: 18,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        onPressed: sayAnd(context, type.label, () => _pick(type)),
        child: Text(type.label),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [for (final type in BusinessType.values) chip(type)],
      ),
    );
  }

  Widget _list(List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          children[i],
        ],
      ],
    );
  }

  Widget _message(String text, {bool retry = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (retry) ...[
            const SizedBox(height: 20),
            ElevatedButton(onPressed: _load, child: const Text('다시 불러오기')),
          ],
        ],
      ),
    );
  }

  /// 노란 알림 상자(단계별 탭 맨 위).
  Widget _notice(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 26,
            color: Color(0xFF5A4300),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                height: 1.45,
                color: Color(0xFF5A4300),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── 요약 ─────────────

  Widget _tile(String label, String value, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: statMuted)),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot({required bool success}) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: success ? statGreen : Colors.white,
        border: success ? null : Border.all(color: statRed, width: 3),
      ),
    );
  }

  Widget _summaryTab(MissionStats s) {
    final first = s.firstSec;
    final latest = s.latestSec;
    String? change;
    if (first != null && latest != null) {
      final diff = first - latest;
      change = diff > 0
          ? '처음보다 ${tookText(diff)} 빨라졌어요'
          : (diff < 0 ? '처음보다 ${tookText(-diff)} 더 걸렸어요' : '처음과 같아요');
    }
    final weeks = s.weekly;
    return _list([
      LayoutBuilder(
        builder: (context, box) {
          final columns =
              (box.maxWidth / MediaQuery.textScalerOf(context).scale(105))
                  .floor()
                  .clamp(1, 3);
          final width = (box.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tile in [
                _tile('도전', '${s.total}번'),
                _tile('성공률', '${s.successRate}%', color: statGreen),
                _tile('평균 시간', tookText(s.avgSec)),
              ])
                SizedBox(width: width, child: tile),
            ],
          );
        },
      ),
      StatCard(
        title: '걸린 시간 변화',
        note: '최근 ${s.recent.length}번',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _legendDot(success: true),
                const SizedBox(width: 4),
                const Text(
                  '성공',
                  style: TextStyle(fontSize: 16, color: statMuted),
                ),
                const SizedBox(width: 14),
                _legendDot(success: false),
                const SizedBox(width: 4),
                const Text(
                  '실패',
                  style: TextStyle(fontSize: 16, color: statMuted),
                ),
              ],
            ),
            if (change != null) ...[
              const SizedBox(height: 4),
              Text(
                change,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: statGreen,
                ),
              ),
            ],
            const SizedBox(height: 6),
            if (s.recent.length >= 2)
              TimeLineChart(attempts: s.recent)
            else
              const Text(
                '두 번 넘게 도전하면 그래프가 나와요.',
                style: TextStyle(fontSize: 18),
              ),
          ],
        ),
      ),
      if (weeks.isNotEmpty)
        StatCard(
          title: '주별 성공률',
          note: '월요일부터 한 주',
          child: Column(
            children: [
              for (var i = 0; i < weeks.length; i++)
                StatBar(
                  label:
                      '${weeks[i].weekStart.month}/${weeks[i].weekStart.day}',
                  labelWidth: 60,
                  valueWidth: 110,
                  fraction: weeks[i].successRate / 100,
                  value:
                      '${weeks[i].successRate}% (${weeks[i].success}/${weeks[i].total})',
                  color: i == weeks.length - 1
                      ? statGreen
                      : const Color(0xFF7DB394),
                  strong: i == weeks.length - 1,
                ),
            ],
          ),
        ),
    ]);
  }

  // ───────────── 단계별 ─────────────

  Widget _stepsTab(MissionStats s) {
    final steps = s.steps;
    if (steps.isEmpty) {
      return _list([_message('단계별 기록이 아직 없어요.\n미션을 해 보면 여기에 쌓여요.')]);
    }
    final slowest = steps.reduce((a, b) => b.avgSec > a.avgSec ? b : a);
    final hardest = s.hardestStep;
    final String notice;
    if (hardest == null) {
      notice = '${slowest.name}에서 가장 오래 걸려요. 실수는 없어요.';
    } else if (hardest.name == slowest.name) {
      notice = '${slowest.name}에서 가장 오래 걸리고, 실수도 가장 많아요.';
    } else {
      notice = '${slowest.name}에서 가장 오래 걸리고, 실수는 ${hardest.name}에서 가장 많아요.';
    }
    final maxSec = slowest.avgSec <= 0 ? 1.0 : slowest.avgSec;
    final rates = [
      for (final st in steps) st.tries == 0 ? 0.0 : st.mistakes / st.tries,
    ];
    final maxRate = rates.reduce(math.max);
    return _list([
      _notice(notice),
      StatCard(
        title: '단계별 평균 시간',
        note: '${_type.label} ${s.total}번 기준',
        child: Column(
          children: [
            for (final st in steps)
              StatBar(
                label: st.name,
                fraction: st.avgSec / maxSec,
                value: '${st.avgSec.toStringAsFixed(1)}초',
                color: st == slowest
                    ? NotebookPaper.pen
                    : const Color(0xFF8FA9D3),
                strong: st == slowest,
                valueWidth: 70,
              ),
          ],
        ),
      ),
      StatCard(
        title: '단계별 실수',
        note: '도전 1번당 평균',
        child: maxRate == 0
            ? const Text('실수가 없어요. 잘하고 있어요!', style: TextStyle(fontSize: 18))
            : Column(
                children: [
                  for (var i = 0; i < steps.length; i++)
                    StatBar(
                      label: steps[i].name,
                      fraction: rates[i] / maxRate,
                      value: _per(steps[i].mistakes, steps[i].tries),
                      color: rates[i] == maxRate
                          ? statRed
                          : const Color(0xFFD99A9A),
                      strong: rates[i] == maxRate,
                      valueWidth: 70,
                    ),
                ],
              ),
      ),
    ]);
  }

  // ───────────── 실수 ─────────────

  Widget _modeTile(String title, Color color, String value, String note) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border(top: BorderSide(color: color, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              note,
              style: const TextStyle(
                fontSize: 15,
                color: statMuted,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mistakesTab(MissionStats s) {
    final reasons = s.failReasons;
    final voice = s.inputOf(InputMode.voice);
    final touch = s.inputOf(InputMode.touch);
    return _list([
      StatCard(
        title: '자주 틀린 점',
        note: '${_type.label} ${s.total}번 기준',
        child: reasons.isEmpty
            ? const Text('틀린 적이 없어요. 잘하고 있어요!', style: TextStyle(fontSize: 18))
            : Column(
                children: [
                  for (var i = 0; i < reasons.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        border: i == reasons.length - 1
                            ? null
                            : const Border(
                                bottom: BorderSide(color: statTrack),
                              ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == 0 ? statRed : const Color(0xFFD99A9A),
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: i == 0
                                    ? Colors.white
                                    : NotebookPaper.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              reasons[i].reason,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${reasons[i].count}번',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: i == 0 ? statRed : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _modeTile(
              '말로 할 때',
              _voiceColor,
              '${voice?.voiceRetry ?? 0}번',
              '다시 말해야 했어요.\n(${voice?.total ?? 0}번 도전)',
            ),
            const SizedBox(width: 10),
            _modeTile(
              '버튼으로 할 때',
              _touchColor,
              '${touch?.mistakes ?? 0}번',
              '뒤로 가거나 잘못 골랐어요.\n(${touch?.total ?? 0}번 도전)',
            ),
          ],
        ),
      ),
    ]);
  }

  // ───────────── 말 vs 버튼 ─────────────

  Widget _compare(
    String title,
    String hint,
    double voiceValue,
    double touchValue,
    String voiceText,
    String touchText,
  ) {
    final most = math.max(voiceValue, touchValue);
    double f(double v) => most <= 0 ? 0 : v / most;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                hint,
                style: const TextStyle(fontSize: 15, color: statMuted),
              ),
            ],
          ),
          StatBar(
            label: '말',
            fraction: f(voiceValue),
            value: voiceText,
            color: _voiceColor,
            strong: true,
            labelWidth: 40,
            valueWidth: 100,
          ),
          StatBar(
            label: '버튼',
            fraction: f(touchValue),
            value: touchText,
            color: _touchColor,
            strong: true,
            labelWidth: 40,
            valueWidth: 100,
          ),
        ],
      ),
    );
  }

  Widget _voiceTab(MissionStats s) {
    final voice = s.inputOf(InputMode.voice);
    final touch = s.inputOf(InputMode.touch);
    final vTotal = voice?.total ?? 0;
    final tTotal = touch?.total ?? 0;
    if (vTotal == 0 && tTotal == 0) {
      return _list([_message('말로 하기·버튼으로 하기를\n골라서 한 기록이 아직 없어요.')]);
    }
    final better = s.betterMode;
    final headline = better == null
        ? (vTotal == 0 || tTotal == 0
              ? '두 방법을 모두 해 보면 비교할 수 있어요'
              : '두 방법 모두 비슷해요')
        : '${better == InputMode.voice ? '말로' : '버튼으로'} 할 때 더 잘했어요';

    String rateText(InputStat? m) => (m?.total ?? 0) == 0
        ? '기록 없음'
        : '${m!.successRate}% (${m.success}/${m.total})';
    String timeText(InputStat? m) =>
        (m?.total ?? 0) == 0 ? '기록 없음' : tookText(m!.avgSec);
    String mistakeText(InputStat? m) =>
        (m?.total ?? 0) == 0 ? '기록 없음' : _per(m!.mistakes, m.total);
    double per(InputStat? m) =>
        (m?.total ?? 0) == 0 ? 0 : m!.mistakes / m.total;

    // 단계별 평균 시간: 두 방식 중 하나라도 있는 단계를 전체 단계 순서대로.
    StepStat? find(InputStat? m, String name) {
      for (final st in m?.steps ?? const <StepStat>[]) {
        if (st.name == name) return st;
      }
      return null;
    }

    final rows = [
      for (final st in s.steps)
        if (find(voice, st.name) != null || find(touch, st.name) != null)
          (st.name, find(voice, st.name)?.avgSec, find(touch, st.name)?.avgSec),
    ];
    double gap((String, double?, double?) r) =>
        r.$2 == null || r.$3 == null ? -1 : (r.$2! - r.$3!).abs();
    final biggest = rows.isEmpty
        ? null
        : rows.reduce((a, b) => gap(b) > gap(a) ? b : a);
    String sec(double? v) => v == null ? '-' : '${v.round()}초';

    const head = TextStyle(fontSize: 16, color: statMuted);
    Widget cell(String text, {TextStyle? style, bool left = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Text(
        text,
        textAlign: left ? TextAlign.left : TextAlign.right,
        style: style ?? const TextStyle(fontSize: 18),
      ),
    );

    return _list([
      StatCard(
        color: const Color(0xFFE6EDF8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              headline,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: NotebookPaper.pen,
              ),
            ),
            Text(
              '말로 $vTotal번, 버튼으로 $tTotal번 해 봤어요',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
      StatCard(
        child: Column(
          children: [
            _compare(
              '성공률',
              '높을수록 좋아요',
              (voice?.successRate ?? 0).toDouble(),
              (touch?.successRate ?? 0).toDouble(),
              rateText(voice),
              rateText(touch),
            ),
            _compare(
              '평균 걸린 시간',
              '짧을수록 좋아요',
              vTotal == 0 ? 0 : voice!.avgSec.toDouble(),
              tTotal == 0 ? 0 : touch!.avgSec.toDouble(),
              timeText(voice),
              timeText(touch),
            ),
            _compare(
              '실수 (도전 1번당)',
              '적을수록 좋아요',
              per(voice),
              per(touch),
              mistakeText(voice),
              mistakeText(touch),
            ),
          ],
        ),
      ),
      if (rows.isNotEmpty)
        StatCard(
          title: '단계별 평균 시간',
          note: biggest != null && gap(biggest) > 0
              ? '${biggest.$1}에서 차이가 커요'
              : null,
          child: Table(
            columnWidths: const {0: FlexColumnWidth(1.3)},
            border: const TableBorder(
              horizontalInside: BorderSide(color: statTrack),
            ),
            children: [
              TableRow(
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFD5DAE1), width: 2),
                  ),
                ),
                children: [
                  cell('단계', style: head, left: true),
                  cell(
                    '말',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _voiceColor,
                    ),
                  ),
                  cell(
                    '버튼',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _touchColor,
                    ),
                  ),
                  cell('차이', style: head),
                ],
              ),
              for (final r in rows)
                TableRow(
                  decoration: BoxDecoration(
                    color: r == biggest && gap(r) > 0
                        ? const Color(0xFFE6EDF8)
                        : null,
                  ),
                  children: [
                    cell(
                      r.$1,
                      left: true,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    cell(sec(r.$2)),
                    cell(sec(r.$3)),
                    cell(
                      gap(r) < 0 ? '-' : '${gap(r).round()}초',
                      style: const TextStyle(fontSize: 18, color: statMuted),
                    ),
                  ],
                ),
            ],
          ),
        ),
    ]);
  }

  Widget _tabs() => Material(
    color: NotebookPaper.paper,
    child: LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxWidth < MediaQuery.textScalerOf(context).scale(340);
        return TabBar(
          labelColor: NotebookPaper.pen,
          unselectedLabelColor: statMuted,
          indicatorColor: NotebookPaper.pen,
          indicatorWeight: 3,
          labelPadding: const EdgeInsets.symmetric(horizontal: 3),
          labelStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
          tabs: [
            for (final name in const ['요약', '단계별', '실수', '말 vs 버튼'])
              Tab(
                height: compact ? 66 : 52,
                child: Text(name, softWrap: true, textAlign: TextAlign.center),
              ),
          ],
        );
      },
    ),
  );

  Widget _results() => FutureBuilder<MissionStats?>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final stats = snapshot.data;
      if (stats == null) {
        return _list([
          _message('통계를 불러오지 못했어요.\n잠시 후 다시 눌러 주세요.', retry: true),
        ]);
      }
      if (stats.total == 0) {
        return _list([_message('${_type.label} 미션 기록이 아직 없어요.')]);
      }
      return TabBarView(
        children: [
          _summaryTab(stats),
          _stepsTab(stats),
          _mistakesTab(stats),
          _voiceTab(stats),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    const guide = '가족이나 선생님과 함께 보세요.';
    final body = _member == null
        ? NotebookScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(guide),
                _message('로그인하고 미션을 하면\n여기에 통계가 쌓여요.'),
              ],
            ),
          )
        : DefaultTabController(
            length: 4,
            child: Column(
              children: [
                _tabs(),
                Expanded(
                  child: NestedScrollView(
                    headerSliverBuilder: (_, _) => [
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
                          child: Text(
                            guide,
                            style: TextStyle(
                              color: NotebookPaper.mutedInk,
                              fontSize: 17,
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(child: _chips()),
                    ],
                    body: _results(),
                  ),
                ),
              ],
            ),
          );
    return NotebookTheme(
      child: KioskScaffold(
        title: '자세한 통계',
        wrapTitle: true,
        guide: guide,
        showGuide: false,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: body,
          ),
        ),
      ),
    );
  }
}
