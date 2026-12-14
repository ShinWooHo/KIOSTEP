import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/screens/common/home_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../../core/format.dart';
import '../../core/practice_flow.dart';
import '../../data/auth_repository.dart';
import '../../data/credit_repository.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/today_mission_cache.dart';
import '../../data/mock/mock_missions.dart';
import '../../data/models.dart';
import '../../widgets/age_verify_card.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/mission_steps.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import '../../widgets/practice_tone.dart';
import 'credit_shop_screen.dart';
import 'login_screen.dart';
import 'member_home_drawer.dart';
import 'mission_record_list_screen.dart';
import 'mode_select_screen.dart';
import 'settings_screen.dart';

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

/// 오늘의 미션 카드 강조색(연습 방식 화면의 미션하기 카드와 같은 갈색).
const Color _missionInk = Color(0xFFD9480F);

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
        builder: (_) => CreditShopScreen(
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
        guest ? _askLogin('크레딧샵', Icons.storefront_rounded, ToneColors.credit) : _openShop();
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
            .push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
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
        .push(MaterialPageRoute(builder: (_) => const LoginScreen()));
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
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.HomeScreen(random: widget.random, missionRepository: widget.missionRepository);
    final member = _member;
    final guide = member == null
        ? '오늘의 미션에 도전해 보세요.'
        : '${member.name}님, 오늘의 미션에 도전해 보세요.';
    final now = DateTime.now();
    const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        drawerTheme: theme.drawerTheme.copyWith(
          scrimColor: const Color(0x57242D43),
        ),
        appBarTheme: theme.appBarTheme.copyWith(
          centerTitle: true,
          titleSpacing: 0,
          leadingWidth: 96,
          toolbarHeight: 64,
          actionsPadding: EdgeInsets.zero,
          elevation: 0,
          backgroundColor: NotebookPaper.paper,
          foregroundColor: NotebookPaper.ink,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: const TextStyle(
            color: NotebookPaper.ink,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
          shape: const Border(bottom: BorderSide(color: NotebookPaper.rule)),
        ),
      ),
      child: KioskScaffold(
        title: '키오스텝',
        guide: guide,
        showGuide: false,
        showAd: true,
        wrapTitle: true,
        drawer: MemberHomeDrawer(member: member, onSelected: _openMenuItem),
        leading: Builder(
          builder: (context) => TextButton(
            style: TextButton.styleFrom(
              foregroundColor: NotebookPaper.ink,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            onPressed: () => Scaffold.of(context).openDrawer(),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.menu_rounded, size: 24),
                SizedBox(width: 4),
                Text(
                  '메뉴',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
        body: ColoredBox(
          color: NotebookPaper.desk,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 716),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NotebookPaper(
                      pageId: _today?.id,
                      loadingNextPage: _loadingMission,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${now.month}월 ${now.day}일  ·  ${weekdays[now.weekday - 1]}요일',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: NotebookPaper.mutedInk,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Semantics(
                            header: true,
                            child: const Text.rich(
                              // 큰 글씨에서는 '미션'을 한 단어로 줄바꿈한다.
                              TextSpan(
                                text: '오늘의 미\u2060션',
                                semanticsLabel: '오늘의 미션',
                              ),
                              style: TextStyle(
                                fontSize: 37,
                                fontWeight: FontWeight.w800,
                                height: 1.22,
                                letterSpacing: -1.5,
                                color: NotebookPaper.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            guide,
                            style: const TextStyle(
                              fontSize: 17,
                              color: NotebookPaper.mutedInk,
                            ),
                          ),
                          const SizedBox(height: 25),
                          _TodayMission(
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    TornMenuPaper(
                      color: const Color(0xFFDDF5E8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: const Text(
                              '키오스크 연습',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: NotebookPaper.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final minWidth = _PracticeLink.minimumWidth(
                                context,
                              );
                              final columns = (constraints.maxWidth / minWidth)
                                  .floor()
                                  .clamp(
                                    1,
                                    constraints.maxWidth >= 480 ? 3 : 2,
                                  );
                              return CustomPaint(
                                foregroundPainter: _PracticeRules(columns),
                                child: Wrap(
                                  children: [
                                    for (final type in BusinessType.values)
                                      SizedBox(
                                        width: constraints.maxWidth / columns,
                                        child: _PracticeLink(
                                          type: type,
                                          onTap: () async {
                                            await Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    ModeSelectScreen(
                                                      type: type,
                                                    ),
                                              ),
                                            );
                                            if (mounted) _checkDone();
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TodayMission extends StatelessWidget {
  const _TodayMission({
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
      return const LinearProgressIndicator(
        semanticsLabel: '오늘의 미션을 만들고 있어요',
        color: _missionInk,
        backgroundColor: Color(0xFFFFE6DA),
      );
    }
    final limit = mission.timeLimitSec;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          // 카페·패스트푸드 미션은 어느 가게에서 하는지 보여 준다.
          '${mission.type.emoji} ${mission.placeName ?? mission.type.label}',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: _missionInk,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          child: Text(
            mission.title,
            style: const TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.w800,
              color: NotebookPaper.ink,
              letterSpacing: -0.7,
              height: 1.28,
            ),
          ),
        ),
        if (mission.story != null) ...[
          const SizedBox(height: 8),
          Text(
            mission.story!,
            style: const TextStyle(
              fontSize: 18,
              height: 1.42,
              color: NotebookPaper.mutedInk,
            ),
          ),
        ],
        const SizedBox(height: 12),
        MissionSteps(mission: mission, color: NotebookPaper.ink),
        const SizedBox(height: 10),
        Text(
          [
            '${mission.level.label} ${'★' * mission.level.stars}',
            limit == null ? '시간 제한 없음' : '제한 시간 ${limit ~/ 60}분',
          ].join('   ·   '),
          style: const TextStyle(fontSize: 17, color: NotebookPaper.mutedInk),
        ),
        if (mission.credit > 0 && (canEarn || earnedToday)) ...[
          const SizedBox(height: 8),
          Text(
            earnedToday
                ? '오늘 크레딧은 받았어요. 내일 또 받을 수 있어요.'
                : '해내면 ${credits(mission.credit)}을 받아요 (하루 한 번)',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: _missionInk,
            ),
          ),
        ],
        if (done) ...[
          const SizedBox(height: 8),
          const Text(
            '✓ 오늘 미션을 해냈어요!',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Color(0xFF29624E),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(138, 54),
                backgroundColor: _missionInk,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(done ? '한 번 더 하기' : '도전하기'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 50),
                foregroundColor: _missionInk,
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: onReroll,
              icon: onReroll != null
                  ? const Icon(Icons.refresh_rounded, size: 22)
                  : const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        color: _missionInk,
                        strokeWidth: 2,
                        semanticsLabel: '다음 미션을 불러오는 중',
                      ),
                    ),
              label: const Text('새 미션 받기'),
            ),
          ],
        ),
      ],
    );
  }
}

class _PracticeLink extends StatefulWidget {
  const _PracticeLink({required this.type, required this.onTap});
  final BusinessType type;
  final VoidCallback onTap;

  static const labelStyle = TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.w700,
  );
  static const horizontalPadding = 6.0;

  static double minimumWidth(BuildContext context) {
    final style =
        Theme.of(context).textTheme.labelLarge?.merge(labelStyle) ?? labelStyle;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 48.0;
    for (final type in BusinessType.values) {
      painter.text = TextSpan(text: type.label, style: style);
      painter.layout();
      widest = max(widest, painter.width);
    }
    painter.dispose();
    return widest.ceilToDouble() + horizontalPadding * 2;
  }

  @override
  State<_PracticeLink> createState() => _PracticeLinkState();
}

class _PracticeLinkState extends State<_PracticeLink> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (value) => setState(() => _pressed = value),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: _PracticeLink.horizontalPadding,
              vertical: 10,
            ),
            child: AnimatedScale(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              scale: _pressed && !reduceMotion ? .96 : 1,
              child: Column(
                children: [
                  Image.asset(
                    'assets/illustrations/categories/${widget.type.name}.webp',
                    width: 74,
                    height: 58,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.type.label,
                    textAlign: TextAlign.center,
                    style: _PracticeLink.labelStyle.copyWith(
                      color: NotebookPaper.ink,
                    ),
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

class _PracticeRules extends CustomPainter {
  const _PracticeRules(this.columns);
  final int columns;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = const Color(0xFF8FC9A8)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    final rows = (BusinessType.values.length / columns).ceil();
    for (var col = 1; col < columns; col++) {
      final x = size.width * col / columns;
      for (double y = 2; y < size.height - 2; y += 7) {
        canvas.drawLine(Offset(x, y), Offset(x, min(y + 2, size.height)), pen);
      }
    }
    for (var row = 1; row < rows; row++) {
      final y = size.height * row / rows;
      for (double x = 2; x < size.width - 2; x += 7) {
        canvas.drawLine(Offset(x, y), Offset(min(x + 2, size.width), y), pen);
      }
    }
  }

  // 장식 선이 아래 업종 버튼의 터치를 가로채지 않게 한다.
  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_PracticeRules oldDelegate) =>
      columns != oldDelegate.columns;
}
