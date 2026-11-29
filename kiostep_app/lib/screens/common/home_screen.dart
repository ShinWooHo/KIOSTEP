import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/practice_flow.dart';
import '../../data/auth_repository.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mock/mock_missions.dart';
import '../../data/models.dart';
import '../../widgets/age_verify_card.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/input_mode_buttons.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/mission_steps.dart';
import 'mission_history_screen.dart';
import 'mode_select_screen.dart';

/// 로그인한 회원의 첫 화면.
/// 맨 위에 '오늘의 미션'(카페 또는 기차 중 무작위)을 크게 보여 주고,
/// 그 아래에 업종 세 개를 한 줄로, 맨 아래에 내 미션 기록을 둔다.
/// 나이가 확인되지 않은 회원에게는 맨 위에 '크레딧을 쌓을 수 없어요' 카드를 보여 주고,
/// 거기서 언제든 얼굴로 다시 확인할 수 있다(F-A01).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.random});

  /// 오늘의 미션을 고를 때 쓰는 주사위. 테스트에서 결과를 정할 때 넣는다.
  final Random? random;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Member? _member = AuthRepository.current;

  /// 한 번 만든 오늘의 미션은 앱을 켜 둔 동안 그대로 둔다(화면을 오갈 때마다 바뀌지 않게).
  static Mission? _cached;
  static String? _cachedFor;

  /// 오늘의 미션. 만드는 중이면 null.
  Mission? _today;

  /// 오늘의 미션을 오늘 이미 성공했는지. 서버 기록으로 확인한다.
  bool _doneToday = false;

  /// 오늘 날짜 + 회원. 날이 바뀌거나 다른 회원이 로그인하면 미션을 새로 만든다.
  String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}/${_member?.memberId}';
  }

  @override
  void initState() {
    super.initState();
    if (_cached != null && _cachedFor == _todayKey) {
      _today = _cached;
      _checkDone();
    } else {
      _makeToday();
    }
  }

  late final Random _random = widget.random ?? Random();

  /// 오늘의 미션을 새로 고른다. 카페와 기차 중 하나를 무작위로 정해
  /// 서버(AI)에 그 업종의 새 미션을 부탁하고, 못 받으면 정해 둔 미션을 쓴다.
  /// 병원은 아직 채점하지 않아 뺐다.
  Future<void> _makeToday() async {
    final before = _today;
    setState(() {
      _today = null;
      _doneToday = false;
    });
    final type = _random.nextBool() ? BusinessType.cafe : BusinessType.train;
    final repository = MissionRepository();
    final made = type == BusinessType.cafe
        ? await repository.generateCafeMission()
        : await repository.generateTrainMission();
    if (!mounted) return;
    final mission = made ?? _fixedMission(type, not: before);
    _cached = mission;
    _cachedFor = _todayKey;
    setState(() => _today = mission);
    _checkDone();
  }

  /// 채점할 수 있는 정해 둔 [type] 미션 하나. [not]과는 다른 것을 고른다.
  Mission _fixedMission(BusinessType type, {Mission? not}) {
    final all = [
      for (final m in MockMissions.of(type))
        if ((m.cafeGoal != null || m.trainGoal != null) && m.id != not?.id) m,
    ];
    return all[_random.nextInt(all.length)];
  }

  Future<void> _checkDone() async {
    final member = _member;
    final mission = _today;
    if (member == null || mission == null) return;
    final records = await MissionRepository().fetchResults(member.memberId);
    if (!mounted || records == null || mission.id != _today?.id) return;
    final now = DateTime.now();
    final done = records.any((r) {
      final t = r.createdAt.toLocal();
      return r.missionId == mission.id &&
          r.success &&
          t.year == now.year &&
          t.month == now.month &&
          t.day == now.day;
    });
    setState(() => _doneToday = done);
  }

  Future<void> _startToday() async {
    final mission = _today;
    if (mission == null) return;
    // 말로 할지 버튼으로 할지 먼저 고른다. 그냥 닫으면 시작하지 않는다.
    final mode = await askInputMode(context);
    if (mode == null || !mounted) return;
    startMission(mission, inputMode: mode); // 이때부터 시간을 잰다
    await Navigator.of(context)
        .push(practiceFlowRoute((_) => practiceFirstScreen(mission.type)));
    endMission(); // 이 화면으로 돌아오면 미션 종료
    if (mounted) _checkDone();
  }

  /// 나이가 확인됐다. 다른 화면도 알 수 있게 로그인한 회원 정보까지 바꿔 둔다.
  void _ageVerified() {
    final verified = _member?.withAgeVerified();
    AuthRepository.current = verified;
    setState(() => _member = verified);
  }

  void _logout() {
    AuthRepository.current = null;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    final name = member?.name;
    return KioskScaffold(
      title: '키오스텝',
      guide: name == null ? '오늘의 미션에 도전해 보세요.' : '$name님, 오늘의 미션에 도전해 보세요.',
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          if (member != null && !member.ageVerified) ...[
            AgeVerifyCard(
              memberId: member.memberId,
              onVerified: _ageVerified,
            ),
            const SizedBox(height: 16),
          ],
          _TodayMissionCard(
            mission: _today,
            done: _doneToday,
            onStart: _startToday,
            onReroll: _makeToday,
          ),
          const SizedBox(height: 24),
          Text(
            '어떤 키오스크를 해 볼까요?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          // 업종 세 개를 한 줄에. 누르면 연습하기/미션하기를 고른다.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final type in BusinessType.values) ...[
                  Expanded(
                    child: _TypeTile(
                      type: type,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ModeSelectScreen(type: type),
                          ),
                        );
                        if (mounted) _checkDone();
                      },
                    ),
                  ),
                  if (type != BusinessType.values.last)
                    const SizedBox(width: 12),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          BigChoiceButton(
            leading: '📋',
            label: '내 미션 기록',
            subtitle: '지금까지 한 미션을 봐요',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MissionHistoryScreen()),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _logout,
            child: const Text('로그아웃', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
  }
}

/// 업종 하나를 나타내는 네모 타일(그림 + 이름).
class _TypeTile extends StatelessWidget {
  const _TypeTile({required this.type, required this.onTap});

  final BusinessType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primary, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                type.emoji,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 44),
              ),
              const SizedBox(height: 8),
              Text(
                type.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 첫 화면 맨 위의 '오늘의 미션' 카드.
class _TodayMissionCard extends StatelessWidget {
  const _TodayMissionCard({
    required this.mission,
    required this.done,
    required this.onStart,
    required this.onReroll,
  });

  /// 만드는 중이면 null.
  final Mission? mission;
  final bool done;
  final VoidCallback onStart;
  final VoidCallback onReroll;

  static const _ink = Color(0xFF1F1F1F);

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppTheme.primary,
          Color.lerp(AppTheme.primary, Colors.black, 0.35)!,
        ],
      ),
    );
    final mission = this.mission;
    if (mission == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
        decoration: decoration,
        child: const Column(
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 20),
            Text(
              '오늘의 미션을 만들고 있어요…',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }
    final limit = mission.timeLimitSec;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.accent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '🎯 오늘의 미션',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _ink,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${mission.type.emoji} ${mission.type.label}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            mission.title,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          if (mission.story != null) ...[
            const SizedBox(height: 6),
            Text(
              mission.story!,
              style: const TextStyle(fontSize: 19, color: Colors.white70),
            ),
          ],
          const SizedBox(height: 10),
          MissionSteps(mission: mission, color: Colors.white),
          const SizedBox(height: 12),
          Text(
            [
              '${mission.level.label} ${'★' * mission.level.stars}',
              limit == null ? '시간 제한 없음' : '제한 시간 ${limit ~/ 60}분',
            ].join('  ·  '),
            style: const TextStyle(fontSize: 18, color: Colors.white70),
          ),
          const SizedBox(height: 16),
          if (done)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                '✅ 오늘 미션을 해냈어요!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: _ink,
            ),
            onPressed: onStart,
            child: Text(done ? '한 번 더 하기' : '도전하기'),
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: onReroll,
            icon: const Icon(Icons.refresh, size: 24, color: Colors.white),
            label: const Text(
              '새 미션 받기',
              style: TextStyle(fontSize: 19, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}