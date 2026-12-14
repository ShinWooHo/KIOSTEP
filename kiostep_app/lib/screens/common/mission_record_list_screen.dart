import 'package:material_ui/material_ui.dart';

import '../../classic/widgets/stat_widgets.dart'
    as blue
    show statGreen, statOrange;
import '../../core/app_settings.dart';
import '../../core/app_theme.dart';
import '../../data/auth_repository.dart';
import '../../data/cinema_presets.dart';
import '../../data/hospital_missions.dart';
import '../../data/mission_repository.dart';
import '../../data/mock/mock_missions.dart';
import '../../data/models.dart';
import '../../widgets/stat_widgets.dart';
import '../../widgets/notebook_paper.dart';
import 'mission_history_screen.dart';

Color _successColor(BuildContext context) =>
    useClassicUi(context) ? blue.statGreen : statGreen;
Color _failureColor(BuildContext context) =>
    useClassicUi(context) ? blue.statOrange : statOrange;

/// F-MS02 내 미션 기록. 로그인한 회원이 한 미션을 최근 것부터 하나씩 보여 준다.
/// 맨 위에서 업종(카페, 기차 등)을 고르면 그 업종의 기록만 보인다.
/// 한 줄마다 날짜와 시간, 업종, 가게, 미션 내용, 결과, 틀린 이유가 보이고,
/// '단계별 기록 보기'를 누르면 어느 단계에서 얼마나 걸렸고 어디서 실수했는지 펼쳐진다.
/// 메뉴의 '내 미션 기록'으로 들어오고, 맨 위 '통계 보기'로 미션 통계 화면을 연다.
class MissionRecordListScreen extends StatefulWidget {
  const MissionRecordListScreen({super.key, this.repository});

  /// 기록을 불러올 곳. 테스트에서 바꿔 끼운다.
  final MissionRepository? repository;

  @override
  State<MissionRecordListScreen> createState() =>
      _MissionRecordListScreenState();
}

class _MissionRecordListScreenState extends State<MissionRecordListScreen> {
  final Member? _member = AuthRepository.current;
  Future<List<MissionRecord>?>? _future;

  /// 고른 업종. null이면 전체 업종.
  BusinessType? _type;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final member = _member;
    if (member == null) return;
    setState(() {
      _future = (widget.repository ?? MissionRepository()).fetchResults(
        member.memberId,
      );
    });
  }

  Widget _message(String text, {bool retry = false}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
      ),
    );
  }

  Widget _list(List<MissionRecord> all) {
    final type = _type;
    final records = type == null
        ? all
        : [
      for (final r in all)
        if (recordMission(r).$1 == type) r,
    ];
    final wins = records.where((r) => r.success).length;
    final ordered = records.indexed.toList()
      ..sort((a, b) {
        final byDate = b.$2.createdAt.compareTo(a.$2.createdAt);
        return byDate == 0 ? a.$1.compareTo(b.$1) : byDate;
      });
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      itemCount: ordered.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    onChanged: (t) => setState(() => _type = t),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            MissionHistoryScreen(repository: widget.repository),
                      ),
                    ),
                    icon: const Icon(Icons.bar_chart, size: 22),
                    label: const RecordText('통계 보기'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              RecordText(
                '${_member!.name} 님의 도전 기록',
                style: const TextStyle(fontSize: 17, color: statMuted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  RecordText(
                    '도전 ${records.length}회',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  RecordText(
                    '성공 $wins회',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: _successColor(context),
                    ),
                  ),
                ],
              ),
              if (records.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 28),
                  child: RecordText(
                    '${type?.label ?? '이 업종'} 기록이 아직 없어요.\n다른 업종을 골라 보세요.',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.4,
                    ),
                  ),
                ),
            ],
          );
        }
        final record = ordered[i - 1].$2;
        final date = record.createdAt.toLocal();
        final newDay =
            i == 1 ||
                !DateUtils.isSameDay(date, ordered[i - 2].$2.createdAt.toLocal());
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (newDay)
              Container(
                margin: const EdgeInsets.only(top: 20),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: NotebookPaper.rule)),
                ),
                child: Semantics(
                  header: true,
                  child: RecordText(
                    recordDateText(date),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _successColor(context),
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
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    return RecordPage(
      title: '내 미션 기록',
      guide: member == null
          ? '로그인하면 미션 기록이 남아요.'
          : '${member.name} 님이 도전한 미션이에요.',
      body: member == null
          ? _message('로그인 없이 둘러보는 중이에요.\n로그인하고 미션을 하면\n여기에 기록이 쌓여요.')
          : FutureBuilder<List<MissionRecord>?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final records = snapshot.data;
          if (records == null) {
            return _message(
              '기록을 불러오지 못했어요.\n잠시 후 다시 눌러 주세요.',
              retry: true,
            );
          }
          if (records.isEmpty) {
            return _message('아직 도전한 미션이 없어요.\n미션을 하나 골라 시작해 보세요.');
          }
          return _list(records);
        },
      ),
    );
  }
}

/// 기록의 업종과 제목. 서버가 보낸 값이 있으면 그것을, 예전 기록이면 미션 번호로 찾는다.
(BusinessType?, String) recordMission(MissionRecord r) {
  var type = r.type;
  var title = r.title;
  if (type == null || title == null) {
    final (guessType, guessTitle) = _guessMission(r.missionId);
    type ??= guessType;
    title ??= guessTitle;
  }
  return (type, title);
}

(BusinessType?, String) _guessMission(String id) {
  if (id == cinemaSoloPreset) return (BusinessType.cinema, '상영작 1인 예매');
  if (id == cinemaCouplePreset) return (BusinessType.cinema, '부부 영화 나들이');
  if (id == cinemaFamilyPreset) return (BusinessType.cinema, '세 명이 나란히 영화 보기');
  for (final mission in [...MockMissions.all, ...hospitalMissions]) {
    if (mission.id == id) return (mission.type, mission.title);
  }
  if (!id.startsWith(generatedMissionIdPrefix)) return (null, id);
  final suffix = id.substring(generatedMissionIdPrefix.length);
  final type = suffix.startsWith('train')
      ? BusinessType.train
      : suffix.startsWith('hospital')
      ? BusinessType.hospital
      : BusinessType.values
      .where((t) => suffix.startsWith('${t.name}-'))
      .firstOrNull ??
      BusinessType.cafe;
  return (type, '새로 만든 ${type.label} 미션');
}

/// 날짜 머리글. 예) "2026년 12월 7일 (월)"
String recordDateText(DateTime date) {
  const days = ['월', '화', '수', '목', '금', '토', '일'];
  return '${date.year}년 ${date.month}월 ${date.day}일 (${days[date.weekday - 1]})';
}

/// 시각. 예) "오후 2:05"
String recordClockText(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  return '${time.hour < 12 ? '오전' : '오후'} $hour:$minute';
}

/// 단계에 머문 시간. 1초가 안 돼도 0초로 보이지 않게 한다. 예) "5초", "1분 3초"
String stepTimeText(int durationMs) {
  final sec = (durationMs / 1000).round();
  return tookText(sec == 0 && durationMs > 0 ? 1 : sec);
}

/// 지난 기록 한 줄. 업종·가게·결과, 미션 제목, 시각·걸린 시간·도전 방식,
/// 미션 내용, 틀린 이유를 보여 주고, 단계별 기록은 눌러서 펼친다.
class MissionRecordEntry extends StatefulWidget {
  const MissionRecordEntry({super.key, required this.record});

  final MissionRecord record;

  @override
  State<MissionRecordEntry> createState() => _MissionRecordEntryState();
}

class _MissionRecordEntryState extends State<MissionRecordEntry> {
  bool _showSteps = false;

  static const _small = TextStyle(fontSize: 16, color: statMuted, height: 1.4);

  Widget _step(int index, MissionRecordStep s) {
    final details = [
      stepTimeText(s.durationMs),
      if (s.touches > 0) '${s.touches}번 누름',
      if (s.voiceTry > 0) '말 ${s.voiceTry}번 중 ${s.voiceOk}번 알아들음',
    ].join(' · ');
    final wrong = s.mistakes > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 30,
            child: RecordText(
              '${index + 1}.',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RecordText(
                  wrong ? '${s.name} · 실수 ${s.mistakes}번' : s.name,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: wrong ? _failureColor(context) : NotebookPaper.ink,
                  ),
                ),
                RecordText(details, style: _small),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    final (type, title) = recordMission(r);
    final color = r.success ? _successColor(context) : _failureColor(context);
    final goal = r.goal?.trim();
    final reasons = [
      for (final line in (r.failReason ?? '').split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (type != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/illustrations/categories/${type.name}.webp',
                      width: 28,
                      height: 25,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 5),
                    RecordText(
                      [type.label, ?r.placeName].join(' · '),
                      style: const TextStyle(fontSize: 16, color: statMuted),
                    ),
                  ],
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    r.success
                        ? Icons.check_circle_outline
                        : Icons.remove_circle_outline,
                    size: 19,
                    color: color,
                  ),
                  const SizedBox(width: 4),
                  RecordText(
                    r.success ? '성공' : '실패',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          RecordText(
            title,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 14,
            children: [
              RecordText(recordClockText(r.createdAt.toLocal()), style: _small),
              RecordText('걸린 시간 ${tookText(r.elapsedSec)}', style: _small),
              if (r.inputMode != null)
                RecordText(r.inputMode!.label, style: _small),
            ],
          ),
          if (goal != null && goal.isNotEmpty && goal != title)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: RecordText(
                '미션 · $goal',
                style: const TextStyle(fontSize: 17, height: 1.4),
              ),
            ),
          if (!r.success && reasons.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final reason in reasons)
                    RecordText(
                      '틀린 곳 · $reason',
                      style: TextStyle(
                        fontSize: 16,
                        color: _failureColor(context),
                        height: 1.4,
                      ),
                    ),
                ],
              ),
            ),
          if (r.steps.isNotEmpty) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 44),
              ),
              onPressed: () => setState(() => _showSteps = !_showSteps),
              icon: Icon(
                _showSteps ? Icons.expand_less : Icons.expand_more,
                size: 24,
              ),
              label: RecordText(
                _showSteps ? '단계별 기록 접기' : '단계별 기록 보기',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (_showSteps)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: NotebookPaper.rule),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final (i, s) in r.steps.indexed) _step(i, s)],
                ),
              ),
          ],
        ],
      ),
    );
  }
}