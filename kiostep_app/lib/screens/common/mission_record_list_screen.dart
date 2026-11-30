import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/auth_repository.dart';
import '../../data/hospital_missions.dart';
import '../../data/mission_repository.dart';
import '../../data/mock/mock_missions.dart';
import '../../widgets/kiosk_scaffold.dart';

/// F-MS02 지난 미션 기록. 로그인한 회원이 한 미션을 최근 것부터 하나씩 보여 준다.
/// '내 미션 기록'(통계) 화면 아래 '지난 기록 모두 보기'로 들어온다.
class MissionRecordListScreen extends StatefulWidget {
  const MissionRecordListScreen({super.key});

  @override
  State<MissionRecordListScreen> createState() => _MissionRecordListScreenState();
}

class _MissionRecordListScreenState extends State<MissionRecordListScreen> {
  static const _green = Color(0xFF1E6B45);
  static const _red = Color(0xFF9C2B2B);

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

  /// 미션 번호(cafe1)를 화면에 보여 줄 제목으로 바꾼다.
  String _title(String missionId) {
    for (final m in [...MockMissions.all, ...hospitalMissions]) {
      if (m.id == missionId) return '${m.type.emoji} ${m.title}';
    }
    // 서버가 그때그때 만든 미션은 제목이 남아 있지 않다.
    if (missionId.startsWith('${generatedMissionIdPrefix}train')) return '🚆 새로 만든 기차 미션';
    if (missionId.startsWith(generatedMissionIdPrefix)) return '☕ 새로 만든 카페 미션';
    return missionId;
  }

  String _when(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.month}월 ${t.day}일 ${two(t.hour)}:${two(t.minute)}';
  }

  String _took(int sec) => sec >= 60 ? '${sec ~/ 60}분 ${sec % 60}초' : '$sec초';

  Widget _message(String text, {bool retry = false}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
      ),
    );
  }

  Widget _recordCard(MissionRecord r) {
    final theme = Theme.of(context);
    final color = r.success ? _green : _red;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _title(r.missionId),
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  r.success ? '성공' : '실패',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_when(r.createdAt)} · 걸린 시간 ${_took(r.elapsedSec)}',
            style: theme.textTheme.bodyLarge,
          ),
          if (!r.success && (r.failReason ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                r.failReason!,
                style: theme.textTheme.bodyLarge?.copyWith(color: _red),
              ),
            ),
        ],
      ),
    );
  }

  Widget _list(List<MissionRecord> records) {
    final wins = records.where((r) => r.success).length;
    return ListView.separated(
      padding: const EdgeInsets.all(AppTheme.pagePadding),
      itemCount: records.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Text(
            '모두 ${records.length}번 도전해서 $wins번 성공했어요.',
            style: Theme.of(context).textTheme.titleLarge,
          );
        }
        return _recordCard(records[i - 1]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    return KioskScaffold(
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
