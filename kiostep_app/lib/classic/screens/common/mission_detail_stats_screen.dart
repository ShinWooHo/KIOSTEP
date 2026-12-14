import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../widgets/notebook_paper.dart';

import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/mission_stats.dart';
import 'package:kiostep_app/data/models.dart';

import '../../widgets/stat_widgets.dart';

import 'package:kiostep_app/screens/common/mission_record_list_screen.dart';

/// F-MS04 자세한 통계(가족·선생님·발표용).
/// 전체 또는 개별 업종의 요약 / 날짜별 / 단계별 / 실수 / 입력 방식 탭으로 본다.
/// 날짜별 탭은 도전 하나하나를 날짜와 시간 순서로, 실수 탭은 틀린 점마다 언제 틀렸는지 보여 준다.
class MissionDetailStatsScreen extends StatefulWidget {
  const MissionDetailStatsScreen({super.key, this.type, this.repository});

  /// 처음에 볼 업종.
  final BusinessType? type;

  /// 테스트에서 가짜 서버를 넣을 때 쓴다. 없으면 진짜 서버.
  final MissionRepository? repository;

  @override
  State<MissionDetailStatsScreen> createState() =>
      _MissionDetailStatsScreenState();
}

class _MissionDetailStatsScreenState extends State<MissionDetailStatsScreen> {
  static const _voiceColor = statGreen;
  static const _touchColor = statOrange;

  final Member? _member = AuthRepository.current;
  late final MissionRepository _repo = widget.repository ?? MissionRepository();
  late BusinessType? _type = widget.type;
  String get _typeLabel => _type?.label ?? '전체 업종';
  Future<MissionStats?>? _future;

  /// 도전 하나하나의 기록(날짜별 탭, 실수 탭의 날짜). 업종은 앱에서 골라 보여 주므로 한 번만 받는다.
  Future<List<MissionRecord>?>? _records;
  List<MissionRecord>? _recordList;

  @override
  void initState() {
    super.initState();
    _loadRecords();
    _load();
  }

  void _loadRecords() {
    final member = _member;
    if (member == null) return;
    final records = _repo.fetchResults(member.memberId);
    _records = records;
    records.then((list) {
      if (mounted) setState(() => _recordList = list);
    });
  }

  /// 고른 업종의 기록만, 최근 것부터.
  List<MissionRecord> _recordsOfType(List<MissionRecord> all) {
    final type = _type;
    final list = [
      for (final r in all)
        if (type == null || recordMission(r).$1 == type) r,
    ];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// 짧은 날짜와 시각. 예) "12월 7일 (월) 오후 2:05"
  static String _when(DateTime time) {
    const days = ['월', '화', '수', '목', '금', '토', '일'];
    return '${time.month}월 ${time.day}일 (${days[time.weekday - 1]}) '
        '${recordClockText(time)}';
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

  String _per(int count, int tries) =>
      '${(tries == 0 ? 0 : count / tries).toStringAsFixed(1)}번';

  // ───────────── 공통 ─────────────

  Widget _list(List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 32, color: NotebookPaper.rule),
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
          RecordText(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (retry) ...[
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _load,
              child: const RecordText('다시 불러오기'),
            ),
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
        color: const Color(0xFFF7EBDF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 26, color: Color(0xFF704125)),
          const SizedBox(width: 10),
          Expanded(
            child: RecordText(
              text,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                height: 1.45,
                color: Color(0xFF704125),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── 요약 ─────────────

  Widget _metrics(MissionStats s) => LayoutBuilder(
    builder: (context, box) {
      final rows = box.maxWidth < MediaQuery.textScalerOf(context).scale(275);
      final metrics = [
        ('도전', '${s.total}번'),
        ('성공률', '${s.successRate}%'),
        ('평균 시간', tookText(s.avgSec)),
      ];
      Widget metric(String label, String value) {
        final caption = RecordText(
          label,
          style: const TextStyle(fontSize: 16, color: statMuted),
        );
        final number = RecordText(
          value,
          style: TextStyle(
            fontSize: 24,
            height: 1.3,
            fontWeight: FontWeight.w800,
            color: label == '성공률' ? statGreen : NotebookPaper.ink,
          ),
        );
        if (rows) {
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [caption, number],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [caption, const SizedBox(height: 4), number],
        );
      }

      return rows
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, value) in metrics)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: metric(label, value),
                  ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, value) in metrics)
                  Expanded(child: metric(label, value)),
              ],
            );
    },
  );

  Widget _legendDot({required bool success}) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: success ? statGreen : Colors.white,
        border: success ? null : Border.all(color: statOrange, width: 3),
      ),
    );
  }

  Widget _summaryTab(MissionStats s) {
    final times = RecentMissionTimes(s.recent);
    final weeks = s.weekly;
    return _list([
      _metrics(s),
      SuccessTimeSection(times, showBars: false),
      StatSection(
        title: '전체 도전 시간',
        note: '최근 ${times.attempts.length}번 · 성공·실패 포함',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _legendDot(success: true),
                const SizedBox(width: 4),
                const RecordText(
                  '성공',
                  style: TextStyle(fontSize: 16, color: statMuted),
                ),
                const SizedBox(width: 14),
                _legendDot(success: false),
                const SizedBox(width: 4),
                const RecordText(
                  '실패',
                  style: TextStyle(fontSize: 16, color: statMuted),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (times.attempts.isNotEmpty)
              TimeLineChart(attempts: times.attempts)
            else
              const RecordText(
                '표시할 도전 시간이 아직 없어요.',
                style: TextStyle(fontSize: 18),
              ),
          ],
        ),
      ),
      if (weeks.isNotEmpty)
        StatSection(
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
                  fraction: weeks[i].total == 0
                      ? 0
                      : weeks[i].success / weeks[i].total,
                  value: weeks[i].total == 0
                      ? '기록 없음'
                      : '${weeks[i].successRate}% (${weeks[i].success}/${weeks[i].total})',
                  color: i == weeks.length - 1 ? statGreen : statSoft,
                  strong: i == weeks.length - 1,
                ),
            ],
          ),
        ),
    ]);
  }

  // ───────────── 날짜별 ─────────────

  Widget _datesTab() => FutureBuilder<List<MissionRecord>?>(
    future: _records,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final all = snapshot.data;
      if (all == null) {
        return _list([_message('기록을 불러오지 못했어요.\n잠시 후 다시 들어와 주세요.')]);
      }
      final records = _recordsOfType(all);
      if (records.isEmpty) {
        return _list([_message('$_typeLabel 미션 기록이 아직 없어요.')]);
      }
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        itemCount: records.length,
        itemBuilder: (context, i) {
          final record = records[i];
          final date = record.createdAt.toLocal();
          final newDay =
              i == 0 ||
              !DateUtils.isSameDay(date, records[i - 1].createdAt.toLocal());
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (newDay)
                Container(
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: NotebookPaper.rule),
                    ),
                  ),
                  child: Semantics(
                    header: true,
                    child: RecordText(
                      recordDateText(date),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: statGreen,
                      ),
                    ),
                  ),
                )
              else
                const Divider(height: 1, color: NotebookPaper.rule),
              MissionRecordEntry(record: record),
            ],
          );
        },
      );
    },
  );

  // ───────────── 단계별 ─────────────

  static const _stepFilterHint = '업종마다 단계가 달라요. 업종을 선택하면 단계별 통계를 볼 수 있어요.';

  Widget _stepsTab(MissionStats s) {
    if (_type == null) return _list([_message(_stepFilterHint)]);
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
      StatSection(
        title: '단계별 평균 시간',
        note: '$_typeLabel ${s.total}번 기준',
        child: Column(
          children: [
            for (final st in steps)
              StatBar(
                label: st.name,
                fraction: st.avgSec / maxSec,
                value: '${st.avgSec.toStringAsFixed(1)}초',
                color: st == slowest ? statGreen : statSoft,
                strong: st == slowest,
                valueWidth: 70,
              ),
          ],
        ),
      ),
      StatSection(
        title: '단계별 실수',
        note: '도전 1번당 평균',
        child: maxRate == 0
            ? const RecordText(
                '실수가 없어요. 잘하고 있어요!',
                style: TextStyle(fontSize: 18),
              )
            : Column(
                children: [
                  for (var i = 0; i < steps.length; i++)
                    StatBar(
                      label: steps[i].name,
                      fraction: rates[i] / maxRate,
                      value: _per(steps[i].mistakes, steps[i].tries),
                      color: rates[i] == maxRate
                          ? statOrange
                          : const Color(0xFFE5BDA3),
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
          color: Colors.transparent,
          border: Border(top: BorderSide(color: color, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RecordText(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            RecordText(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            RecordText(
              note,
              style: const TextStyle(
                fontSize: 16,
                color: statMuted,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// [reason]으로 틀린 도전들(최근 것부터). 기록을 아직 못 받았으면 빈 목록.
  List<MissionRecord> _failedWith(String reason) => [
    for (final r in _recordsOfType(_recordList ?? const []))
      if (!r.success &&
          (r.failReason ?? '').split('\n').any((l) => l.trim() == reason))
        r,
  ];

  /// 틀린 점 아래에 붙는 "언제, 어디서" 줄. 최근 세 번까지.
  Widget _failedWhen(String reason) {
    final failed = _failedWith(reason);
    if (failed.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: 44, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final r in failed.take(3))
            RecordText(
              [
                _when(r.createdAt.toLocal()),
                ?recordMission(r).$1?.label,
                ?r.placeName,
              ].join(' · '),
              style: const TextStyle(
                fontSize: 16,
                color: statMuted,
                height: 1.4,
              ),
            ),
          if (failed.length > 3)
            RecordText(
              '그 밖에 ${failed.length - 3}번 더',
              style: const TextStyle(fontSize: 16, color: statMuted),
            ),
        ],
      ),
    );
  }

  Widget _mistakesTab(MissionStats s) {
    final reasons = s.failReasons;
    final voice = s.inputOf(InputMode.voice);
    final touch = s.inputOf(InputMode.touch);
    return _list([
      StatSection(
        title: '자주 틀린 점',
        note: '$_typeLabel ${s.total}번 기준',
        child: reasons.isEmpty
            ? const RecordText(
                '기록된 실패 사유가 없어요.',
                style: TextStyle(fontSize: 18),
              )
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                padding: const EdgeInsets.all(3),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: i == 0
                                      ? statOrange
                                      : const Color(0xFFE5BDA3),
                                ),
                                child: RecordText(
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
                                child: RecordText(
                                  reasons[i].reason,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              RecordText(
                                '${reasons[i].count}번',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: i == 0 ? statOrange : null,
                                ),
                              ),
                            ],
                          ),
                          _failedWhen(reasons[i].reason),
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
              (voice?.total ?? 0) == 0 ? '기록 없음' : '${voice!.voiceRetry}번',
              voice == null ? '말로 한 기록이 없어요' : '다시 말한 횟수 · ${voice.total}번 도전',
            ),
            const SizedBox(width: 10),
            _modeTile(
              '버튼으로 할 때',
              _touchColor,
              (touch?.total ?? 0) == 0 ? '기록 없음' : '${touch!.mistakes}번',
              touch == null
                  ? '버튼으로 한 기록이 없어요'
                  : '뒤로 가기·선택 실수 · ${touch.total}번 도전',
            ),
          ],
        ),
      ),
    ]);
  }

  // ───────────── 입력 방식 ─────────────

  Widget _compare(
    String title,
    String hint,
    double voiceValue,
    double touchValue,
    String voiceText,
    String touchText, {
    double? upperBound,
  }) {
    final most = upperBound ?? math.max(voiceValue, touchValue);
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
              RecordText(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              RecordText(
                hint,
                style: const TextStyle(fontSize: 16, color: statMuted),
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

    final headline = vTotal == 0 || tTotal == 0
        ? '두 방법을 모두 해 보면 비교할 수 있어요'
        : inputComparison(voice!, touch!);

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
      child: RecordText(
        text,
        textAlign: left ? TextAlign.left : TextAlign.right,
        style: style ?? const TextStyle(fontSize: 18),
      ),
    );

    return _list([
      StatSection(
        color: const Color(0xFFE8F0FA),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RecordText(
              headline,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: statGreen,
              ),
            ),
            RecordText(
              '말로 $vTotal번, 버튼으로 $tTotal번 해 봤어요',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
      StatSection(
        child: Column(
          children: [
            _compare(
              '성공률',
              '높을수록 좋아요',
              vTotal == 0 ? 0 : voice!.success / vTotal,
              tTotal == 0 ? 0 : touch!.success / tTotal,
              rateText(voice),
              rateText(touch),
              upperBound: 1,
            ),
            _compare(
              '평균 걸린 시간',
              '전체 도전 기준',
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
      if (_type == null)
        const StatSection(
          title: '단계별 평균 시간',
          child: RecordText(_stepFilterHint),
        )
      else if (rows.isNotEmpty)
        StatSection(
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
                    bottom: BorderSide(color: Color(0xFFDAB99D), width: 2),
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
                        ? const Color(0xFFE8F0FA)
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
          labelColor: NotebookPaper.ink,
          unselectedLabelColor: statMuted,
          indicatorColor: statOrange,
          indicatorWeight: 3,
          labelPadding: const EdgeInsets.symmetric(horizontal: 3),
          labelStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
          tabs: [
            for (final name in const ['요약', '날짜별', '단계별', '실수', '입력 방식'])
              Tab(
                height: compact
                    ? math.max(56, MediaQuery.textScalerOf(context).scale(46))
                    : 52,
                child: RecordText(
                  compact && name == '입력 방식' ? '입력\n방식' : name,
                  semanticsLabel: name,
                  textAlign: TextAlign.center,
                ),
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
        return _list([_message('$_typeLabel 미션 기록이 아직 없어요.')]);
      }
      return TabBarView(
        children: [
          _summaryTab(stats),
          _datesTab(),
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
    return RecordPage(
      title: '자세한 통계',
      guide: guide,
      body: _member == null
          ? _list([
              const RecordText(guide),
              _message('로그인하고 미션을 하면\n여기에 통계가 쌓여요.'),
            ])
          : DefaultTabController(
              length: 5,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          RecordFilter(
                            value: _type,
                            includeAll: true,
                            onChanged: _pick,
                          ),
                          const RecordText(
                            guide,
                            style: TextStyle(fontSize: 16, color: statMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _tabs(),
                  Expanded(child: _results()),
                ],
              ),
            ),
    );
  }
}
