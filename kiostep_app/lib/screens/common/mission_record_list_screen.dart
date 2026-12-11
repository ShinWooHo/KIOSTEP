import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/auth_repository.dart';
import '../../data/cinema_presets.dart';
import '../../data/hospital_missions.dart';
import '../../data/mission_repository.dart';
import '../../data/mock/mock_missions.dart';
import '../../data/models.dart';
import '../../widgets/stat_widgets.dart';
import '../../widgets/notebook_paper.dart';

/// F-MS02 지난 미션 기록. 로그인한 회원이 한 미션을 최근 것부터 하나씩 보여 준다.
/// '내 미션 기록'(통계) 화면 아래 '지난 기록 모두 보기'로 들어온다.
class MissionRecordListScreen extends StatefulWidget {
  const MissionRecordListScreen({super.key});

  @override
  State<MissionRecordListScreen> createState() =>
      _MissionRecordListScreenState();
}

class _MissionRecordListScreenState extends State<MissionRecordListScreen> {
  final Member? _member = AuthRepository.current;
  Future<List<MissionRecord>?>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final member = _member;
    if (member == null) return;
    setState(() {
      _future = MissionRepository().fetchResults(member.memberId);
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

  /// 서버 생성 기록에는 미션 제목이 없을 수 있어 기존 업종별 이름을 사용한다.
  (BusinessType?, String) _mission(String id) {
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

  String _clock(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Widget _entry(MissionRecord r, DateTime time) {
    final (type, title) = _mission(r.missionId);
    final color = r.success ? statGreen : statOrange;
    final reason = r.failReason?.trim();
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
                      type.label,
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
              RecordText(
                _clock(time),
                style: const TextStyle(fontSize: 16, color: statMuted),
              ),
              RecordText(
                '걸린 시간 ${tookText(r.elapsedSec)}',
                style: const TextStyle(fontSize: 16, color: statMuted),
              ),
            ],
          ),
          if (!r.success && reason != null && reason.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: RecordText(
                '실패 사유 · $reason',
                style: const TextStyle(
                  fontSize: 16,
                  color: statOrange,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _list(List<MissionRecord> records) {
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
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: statGreen,
                    ),
                  ),
                ],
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
                    '${date.year}년 ${date.month}월 ${date.day}일',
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
            _entry(record, date),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    return RecordPage(
      title: '지난 기록',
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
