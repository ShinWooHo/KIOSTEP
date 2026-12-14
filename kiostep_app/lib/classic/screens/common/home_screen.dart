import 'dart:math';

import 'package:material_ui/material_ui.dart';
// 다음 화면은 설정을 보고 모양을 고르는 화면으로 연다(직관적인 화면을 끄면 바로 새 화면이 되게).
import 'package:kiostep_app/screens/common/credit_shop_screen.dart' as screens;
import 'package:kiostep_app/screens/common/settings_screen.dart' as screens;
import 'package:kiostep_app/screens/common/login_screen.dart' as screens;
import 'package:kiostep_app/screens/common/mode_select_screen.dart' as screens;

import 'package:kiostep_app/core/format.dart';
import 'package:kiostep_app/core/practice_flow.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/credit_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/today_mission_cache.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/widgets/age_verify_card.dart';

import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/stat_widgets.dart' show tookText;

import 'package:kiostep_app/core/app_theme.dart';

import '../../widgets/notebook_theme.dart';
import '../../widgets/practice_tone.dart';
import 'member_home_drawer.dart';

import 'package:kiostep_app/screens/common/mission_record_list_screen.dart';

import 'mode_select_screen.dart';

/// 로그인한 회원의 첫 화면.
/// 오늘의 미션과 업종 연습은 본문에, 회원 기능은 왼쪽 메뉴에 둔다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.random, this.missionRepository});

  /// 오늘의 미션을 고를 때 쓰는 주사위. 테스트에서 결과를 정할 때 넣는다.
  final Random? random;
  final MissionRepository? missionRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Member? _member = AuthRepository.current;


  /// 오늘의 미션. 만드는 중이면 null.
  Mission? _today;
  bool _loadingMission = false;

  /// 오늘의 미션을 오늘 이미 성공했는지. 서버 기록으로 확인한다.
  bool _doneToday = false;

  /// 오늘 미션 크레딧을 이미 받았는지(하루 한 번).
  bool _earnedToday = false;

  /// 오늘 날짜 + 회원. 날이 바뀌거나 다른 회원이 로그인하면 미션을 새로 만든다.
  String get _todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}/${_member?.memberId}';
  }

  @override
  void initState() {
    super.initState();
    // 한 번 만든 오늘의 미션은 앱을 켜 둔 동안 그대로 둔다(화면이나 화면 모양을 바꿔도).
    if (TodayMissionCache.mission != null &&
        TodayMissionCache.key == _todayKey) {
      _today = TodayMissionCache.mission;
      _checkDone();
    } else {
      _makeToday();
    }
    _refreshMember();
  }

  /// 가진 크레딧과 나이 확인 상태를 서버에서 다시 읽는다. 서버에 못 붙으면 그대로 둔다.
  Future<void> _refreshMember() async {
    final id = _member?.memberId;
    if (id == null) return;
    final fresh = await AuthRepository().refresh();
    final credit = await CreditRepository().fetch(id);
    if (!mounted) return;
    setState(() {
      if (fresh != null && AuthRepository.current?.memberId == id) {
        _member = AuthRepository.current;
      }
      if (credit != null) _earnedToday = credit.earnedToday;
    });
  }

  late final Random _random = widget.random ?? Random();
  late final _missions = widget.missionRepository ?? MissionRepository();

  /// 업종을 무작위로 고른다. 서버 생성이 실패하면 해당 업종의 기본 미션을 쓴다.
  Future<void> _makeToday() async {
    if (_loadingMission) return;
    final before = _today;
    setState(() => _loadingMission = true);
    final type =
        BusinessType.values[_random.nextInt(BusinessType.values.length)];
    final made = await _missions.generateMission(type, daily: true);
    if (!mounted) return;
    final mission = made != null && !_sameTask(made, before)
        ? made
        : _fixedMission(type, not: before);
    TodayMissionCache.mission = mission;
    TodayMissionCache.key = _todayKey;
    setState(() {
      _today = mission;
      _doneToday = false;
      _loadingMission = false;
    });
    _checkDone();
  }

  /// 채점할 수 있는 정해 둔 [type] 미션 하나. [not]과는 다른 것을 고른다.
  Mission _fixedMission(BusinessType type, {Mission? not}) {
    final all = [
      for (final m in MockMissions.of(type))
        if (m.gradable && !_sameTask(m, not)) m,
    ];
    return all[_random.nextInt(all.length)];
  }

  bool _sameTask(Mission next, Mission? previous) =>
      previous != null &&
      (next.id == previous.id ||
          (next.type == previous.type &&
              next.cafeBrand == previous.cafeBrand &&
              next.goal == previous.goal));

  Future<void> _checkDone() async {
    final member = _member;
    final mission = _today;
    if (member == null || mission == null) return;
    final records = await _missions.fetchResults(member.memberId);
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
    // 말로 할지 버튼으로 할지 고르지 않고 바로 시작한다(미션 중에 둘 다 쓸 수 있다).
    startMission(mission); // 이때부터 시간을 잰다
    await Navigator.of(context)
        .push(practiceFlowRoute((_) => practiceFirstScreen(mission.type)));
    endMission(); // 이 화면으로 돌아오면 미션 종료
    if (!mounted) return;
    _checkDone();
    _refreshMember();
  }

  Future<void> _openShop() async {
    final member = _member;
    if (member == null) return;
    void updateVerification(bool verified) {
      final current = AuthRepository.current;
      if (!mounted || current == null || current.memberId != member.memberId) {
        return;
      }
      final updated = current.withAgeVerification(expired: !verified);
      AuthRepository.current = updated;
      setState(() => _member = updated);
    }

    var canExchange = member.ageVerified && !member.ageVerifyExpired;
    if (!canExchange) {
      final verified = await showNotebookDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('크레딧샵 이용 안내'),
          content: AgeVerifyCard(
            memberId: member.memberId,
            expired: member.ageVerifyExpired,
            onVerified: () => Navigator.pop(dialogContext, true),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('돌아가기'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('상점 둘러보기'),
            ),
          ],
        ),
      );
      if (!mounted || verified == null) return;
      if (verified) {
        updateVerification(true);
        canExchange = true;
      }
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => screens.CreditShopScreen(
          memberId: member.memberId,
          ageVerified: canExchange,
          onAgeVerificationChanged: updateVerification,
        ),
      ),
    );
    if (mounted) _refreshMember();
  }

  void _openMenuItem(MemberMenuItem item) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    // 로그인 없이 둘러보는 중이면 회원 기능을 누를 때 로그인을 권한다.
    final guest = _member == null;
    switch (item) {
      case MemberMenuItem.shop:
        guest
            ? _askLogin('크레딧샵', Icons.storefront_rounded, ToneColors.credit)
            : _openShop();
      case MemberMenuItem.history:
        if (guest) {
          _askLogin('내 미션 기록', Icons.assignment_rounded, ToneColors.practice);
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MissionRecordListScreen()),
          );
        }
      case MemberMenuItem.settings:
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const screens.SettingsScreen()));
      case MemberMenuItem.logout:
        guest ? _goLogin() : _logout();
    }
  }

  void _logout() {
    AuthRepository.current = null;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _goLogin() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const screens.LoginScreen()));
  }

  /// 로그인 없이 둘러보는 사람이 회원 전용 기능([feature])을 누르면 로그인하러 갈지 묻는다.
  Future<void> _askLogin(String feature, IconData icon, ToneColors tone) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ToneDialog(
        title: '$feature은 로그인하면 볼 수 있어요',
        sticker: ToneDot(icon: icon, color: tone.accent, size: 52),
        actions: [
          FilledButton(
            style: toneFilledButton(ToneColors.practice),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('로그인하러 가기'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: ToneColors.mutedInk,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('나중에 할게요'),
          ),
        ],
        child: ToneCard(
          tone: tone,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: tone.accent, size: 26),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  '로그인 없이 둘러보는 중이에요.\n로그인하면 미션 기록이 남고, 크레딧도 모을 수 있어요.',
                  style: TextStyle(
                    fontSize: 18,
                    height: 1.45,
                    color: ToneColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (go == true && mounted) _goLogin();
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    final guide = member == null
        ? '오늘의 미션에 도전해 보세요.'
        : '${member.name}님, 오늘의 미션에 도전해 보세요.';
    final now = DateTime.now();
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final theme = Theme.of(context);
    final scrollGuide =
        MediaQuery.sizeOf(context).height <
        MediaQuery.textScalerOf(context).scale(350);
    return Theme(
      data: theme.copyWith(
        appBarTheme: theme.appBarTheme.copyWith(
          centerTitle: true,
          titleSpacing: 0,
          leadingWidth: 96,
          toolbarHeight: 64,
          actionsPadding: EdgeInsets.zero,
        ),
      ),
      child: KioskScaffold(
        title: '키오스텝',
        guide: guide,
        showGuide: !scrollGuide,
        showAd: true,
        wrapTitle: true,
        drawer: MemberHomeDrawer(member: member, onSelected: _openMenuItem),
        leading: Builder(
          builder: (context) => TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            onPressed: () => Scaffold.of(context).openDrawer(),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.menu, size: 24),
                SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '메뉴',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (scrollGuide) ...[
                    Text(guide, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    '${now.month}월 ${now.day}일 · ${weekdays[now.weekday - 1]}요일',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    child: _TodayMission(
                      key: ValueKey(_today?.id),
                      mission: _today,
                      done: _doneToday,
                      earnedToday: _earnedToday,
                      canEarn:
                          member != null &&
                          member.ageVerified &&
                          !member.ageVerifyExpired,
                      onStart: _loadingMission ? null : _startToday,
                      onReroll: _loadingMission ? null : _makeToday,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text('키오스크 연습', style: theme.textTheme.titleLarge),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final scale =
                          MediaQuery.textScalerOf(context).scale(20) / 20;
                      final columns = (bounds.maxWidth / (120 * scale))
                          .floor()
                          .clamp(1, 3);
                      const gap = 10.0;
                      final width =
                          (bounds.maxWidth - gap * (columns - 1)) / columns;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final type in BusinessType.values)
                            SizedBox(
                              width: width,
                              child: _TypeTile(
                                type: type,
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          screens.ModeSelectScreen(type: type),
                                    ),
                                  );
                                  if (mounted) _checkDone();
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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

class _TodayMission extends StatelessWidget {
  const _TodayMission({
    super.key,
    required this.mission,
    required this.done,
    required this.earnedToday,
    required this.canEarn,
    required this.onStart,
    required this.onReroll,
  });

  final Mission? mission;
  final bool done;
  final bool earnedToday;
  final bool canEarn;
  final VoidCallback? onStart;
  final VoidCallback? onReroll;

  @override
  Widget build(BuildContext context) {
    final mission = this.mission;
    if (mission == null) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('오늘의 미션을 불러오고 있어요.', style: TextStyle(fontSize: 18)),
          SizedBox(height: 8),
          LinearProgressIndicator(),
        ],
      );
    }

    final steps = mission.steps
        .where((step) => step.trim().isNotEmpty)
        .toList();
    final limit = mission.timeLimitSec;
    const ink = Color(0xFF17263B);
    const secondaryInk = Color(0xFF40536C);
    const detailStyle = TextStyle(
      fontSize: 18,
      height: 1.4,
      color: secondaryInk,
    );
    const taskStyle = TextStyle(
      fontSize: 21,
      height: 1.4,
      color: ink,
      fontWeight: FontWeight.w600,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFA8BEDB)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 4,
            children: [
              Semantics(
                header: true,
                child: const Text(
                  '오늘의 미션',
                  style: TextStyle(
                    fontSize: 20,
                    color: AppTheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '${mission.type.emoji} ${mission.placeName ?? mission.type.label}',
                style: detailStyle,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              mission.title,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.28,
                color: ink,
              ),
            ),
          ),
          if (mission.story?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Text(mission.story!, style: detailStyle),
          ],
          const Divider(height: 24, color: Color(0xFFCBD7E5)),
          Semantics(
            header: true,
            child: const Text(
              '할 일',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
          ),
          if (steps.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(mission.goal, style: taskStyle),
            )
          else
            for (final (index, step) in steps.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      alignment: Alignment.center,
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F0FC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${index + 1}',
                        semanticsLabel: '${index + 1}번',
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.5,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_stepText(step), style: taskStyle)),
                  ],
                ),
              ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              Text('난이도 ${mission.level.label}', style: detailStyle),
              Text(
                limit == null ? '시간 제한 없음' : '제한 시간 ${tookText(limit)}',
                style: detailStyle,
              ),
            ],
          ),
          if (mission.credit > 0 && (canEarn || earnedToday)) ...[
            const SizedBox(height: 6),
            Text(
              earnedToday
                  ? '오늘 크레딧은 받았어요. 내일 또 받을 수 있어요.'
                  : '해내면 ${credits(mission.credit)}을 받아요 (하루 한 번)',
              style: detailStyle,
            ),
          ],
          if (done) ...[
            const SizedBox(height: 6),
            Semantics(
              liveRegion: true,
              child: const Text('오늘 미션을 해냈어요!', style: taskStyle),
            ),
          ],
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 58),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            onPressed: onStart,
            child: Text(
              done ? '한 번 더 하기' : '미션 시작하기',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 52),
              foregroundColor: AppTheme.primary,
              textStyle: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: onReroll,
            icon: onReroll == null
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: '다른 미션을 불러오는 중',
                    ),
                  )
                : const Icon(Icons.refresh_rounded),
            label: const Text('새 미션 받기', textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  // 키오스크에 나오는 메뉴 이름을 그대로 두고 화살표만 말로 풀어 쓴다.
  static String _stepText(String step) {
    for (final menu in const ['사이드 바꾸기', '음료 바꾸기']) {
      final prefix = '$menu → ';
      if (step.startsWith(prefix) && step.length > prefix.length) {
        return '‘$menu’에서 ${step.substring(prefix.length)} 선택';
      }
    }
    return step;
  }
}
