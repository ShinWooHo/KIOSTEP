import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/tap_voice.dart';
import '../../core/voice_service.dart';
import '../../data/auth_repository.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mission_stats.dart';
import '../../data/models.dart';
import '../../widgets/notebook_page.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/stat_widgets.dart';
import 'mission_detail_stats_screen.dart';
import 'mission_record_list_screen.dart';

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
  static const _green = Color(0xFF1E6B45);
  static const _orange = Color(0xFFA65800);
  static const _muted = Color(0xFF4A5160);
  static const _line = Color(0xFFC3CAD5);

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

  String _timeTitle(int first, int latest) {
    final diff = first - latest;
    if (diff > 0) return '처음보다 ${tookText(diff)} 빨라졌어요';
    if (diff < 0) return '처음보다 ${tookText(-diff)} 더 걸렸어요';
    return '처음과 같은 시간이 걸렸어요';
  }

  /// 방식 상자의 제목과 아래 한 줄, 아이콘.
  (String, String, IconData) _modeText(MissionStats s) {
    final better = s.betterMode;
    if (better != null) {
      final word = better == InputMode.voice ? '말로' : '버튼으로';
      return ('$word 할 때 더 잘했어요', '다음에도 $word 해 보세요', better.icon);
    }
    final voiceCount = s.inputOf(InputMode.voice)?.total ?? 0;
    final touchCount = s.inputOf(InputMode.touch)?.total ?? 0;
    if (voiceCount == 0 && touchCount > 0) {
      return ('말로 하기도 해 보세요', '마이크를 누르고 말하면 돼요', Icons.mic);
    }
    if (touchCount == 0 && voiceCount > 0) {
      return ('버튼으로 하기도 해 보세요', '화면을 눌러서 고르면 돼요', Icons.touch_app);
    }
    return ('말로도, 버튼으로도 잘해요', '편한 방법으로 해 보세요', Icons.thumb_up);
  }

  /// '읽어 주기'를 누르면 읽는 말.
  String _summary(MissionStats s) {
    final parts = <String>['${s.total}번 중 ${s.success}번 성공했어요.'];
    final first = s.firstSec;
    final latest = s.latestSec;
    if (first != null && latest != null) {
      parts.add('${_timeTitle(first, latest)}.');
    }
    final hard = s.hardestStep;
    parts.add(
      hard == null ? '어려운 단계 없이 잘하고 있어요.' : '${hard.name} 단계가 조금 어려워요.',
    );
    final (modeTitle, modeSub, _) = _modeText(s);
    parts.add('$modeTitle. $modeSub.');
    return parts.join(' ');
  }

  // ───────────── 조각 ─────────────

  /// 노트 위에 올려 두는 메모 한 장.
  Widget _card({required Widget child, Color? color}) {
    return color == null
        ? NotebookCard(child: child)
        : NotebookCard(color: color, child: child);
  }

  /// 제목 글자. [strong] 부분만 색을 입힌다.
  Widget _title(String before, String strong, String after, Color color) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: before),
          TextSpan(
            text: strong,
            style: TextStyle(color: color),
          ),
          TextSpan(text: after),
        ],
      ),
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        height: 1.35,
        color: NotebookPaper.ink,
      ),
    );
  }

  Widget _message(String text, {bool retry = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Text(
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
              style: NotebookPage.outlinedButton(),
              onPressed: _load,
              child: const Text('다시 불러오기'),
            ),
          ],
        ],
      ),
    );
  }

  /// 전체 / 카페 / 기차 / 병원.
  Widget _chips() {
    Widget chip(String label, BusinessType? type) {
      final selected = _type == type;
      return OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: const StadiumBorder(),
          backgroundColor: selected ? NotebookPaper.pen : Colors.white,
          foregroundColor: selected ? Colors.white : NotebookPaper.ink,
          side: BorderSide(
            color: selected ? NotebookPaper.pen : _line,
            width: 1.5,
          ),
          textStyle: TextStyle(
            fontSize: 19,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        onPressed: sayAnd(context, label, () => _pick(type)),
        child: Text(label),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip('전체', null),
        for (final type in BusinessType.values) chip(type.label, type),
      ],
    );
  }

  Widget _greeting(MissionStats s) {
    final name = _member?.name ?? '';
    final cheer = s.successRate >= 50 ? '잘하고 있어요!' : '조금씩 늘고 있어요!';
    return Row(
      children: [
        Expanded(
          child: Text(
            '$name님,\n$cheer',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.3,
              color: NotebookPaper.ink,
            ),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 52),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: const StadiumBorder(),
            foregroundColor: NotebookPaper.pen,
            backgroundColor: Colors.white,
            side: const BorderSide(color: NotebookPaper.pen, width: 1.5),
            textStyle: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          onPressed: () => voice.speak(_summary(s)),
          icon: const Icon(Icons.volume_up, size: 26),
          label: const Text('읽어 주기'),
        ),
      ],
    );
  }

  /// 성공 도장: 최근 도전마다 성공은 초록 체크, 실패는 빈 점선 동그라미.
  Widget _stamps(MissionStats s) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title('${s.total}번 중 ', '${s.success}번 성공', '했어요', _green),
          const SizedBox(height: 4),
          Text(
            '최근 ${s.recent.length}번',
            style: const TextStyle(fontSize: 17, color: _muted),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in s.recent)
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: a.success ? _green : Colors.white,
                    border: a.success
                        ? null
                        : Border.all(color: _line, width: 2),
                  ),
                  child: a.success
                      ? const Icon(Icons.check, size: 20, color: Colors.white)
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// 처음과 요즘 걸린 시간 막대. 두 번 넘게 해야 보인다.
  Widget? _time(MissionStats s) {
    final first = s.firstSec;
    final latest = s.latestSec;
    if (first == null || latest == null) return null;
    final longest = math.max(first, latest).toDouble();
    final diff = first - latest;
    final strong = diff == 0 ? '' : tookText(diff.abs());
    final title = _timeTitle(first, latest);

    Widget bar(String label, int sec, Color color) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(label, style: const TextStyle(fontSize: 18, color: _muted)),
              Text(
                tookText(sec),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: NotebookPaper.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              minHeight: 12,
              color: color,
              backgroundColor: NotebookPaper.rule,
              value: longest == 0 ? 0 : (sec / longest).clamp(0.0, 1.0),
            ),
          ),
        ],
      );
    }

    final i = strong.isEmpty ? -1 : title.indexOf(strong);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          i < 0
              ? _title(title, '', '', _green)
              : _title(
                  title.substring(0, i),
                  strong,
                  title.substring(i + strong.length),
                  diff > 0 ? _green : _orange,
                ),
          const SizedBox(height: 10),
          bar('처음', first, const Color(0xFF8793AC)),
          const SizedBox(height: 8),
          bar('요즘', latest, _green),
        ],
      ),
    );
  }

  /// 조금 어려운 단계(실수가 가장 많은 단계).
  Widget _hard(MissionStats s) {
    final hard = s.hardestStep;
    if (hard == null) {
      return _card(child: _title('', '어려운 단계 없이', ' 잘하고 있어요', _green));
    }
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title('', hard.name, ' 단계가 조금 어려워요', _orange),
          const SizedBox(height: 6),
          Text(
            '실수 ${hard.mistakes}번 · 평균 ${hard.avgSec.toStringAsFixed(1)}초 걸렸어요',
            style: const TextStyle(fontSize: 18, color: _muted),
          ),
        ],
      ),
    );
  }

  /// 나에게 맞는 방법(말로 / 버튼으로).
  Widget _mode(MissionStats s) {
    final (title, sub, icon) = _modeText(s);
    return _card(
      color: const Color(0xFFE6EFE6),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: NotebookPaper.pen,
            ),
            child: Icon(icon, size: 26, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    height: 1.35,
                    color: NotebookPaper.ink,
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 18,
                    color: NotebookPaper.mutedInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 가족·선생님과 함께 보는 자세한 통계로 가는 버튼.
  Widget _detailButton() {
    return OutlinedButton.icon(
      style: NotebookPage.outlinedButton(),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MissionDetailStatsScreen(
            type: _type ?? BusinessType.cafe,
            repository: widget.repository,
          ),
        ),
      ),
      icon: const Icon(Icons.bar_chart, size: 28),
      label: const Text('자세한 통계 보기 (가족·선생님용)'),
    );
  }

  // ───────────── 화면 ─────────────

  /// 맨 위 업종 고르기 아래에 [children]을 차례로 놓는다.
  Widget _page(List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _chips(),
        for (final c in children) ...[const SizedBox(height: 12), c],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    // 첫 화면(오늘의 미션)과 같은 노트 모양으로 보여 준다.
    return NotebookPage(
      title: '내 미션 기록',
      heading: '내 미션 기록',
      guide: member == null
          ? '로그인하면 미션 기록이 남아요.'
          : '${member.name} 님의 미션 기록이에요.',
      bottom: member == null
          ? null
          : OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const MissionRecordListScreen(),
                ),
              ),
              icon: const Icon(Icons.history, size: 30),
              label: const Text('지난 기록 모두 보기'),
            ),
      child: member == null
          ? Center(
              child: _message('로그인 없이 둘러보는 중이에요.\n로그인하고 미션을 하면\n여기에 기록이 쌓여요.'),
            )
          : FutureBuilder<MissionStats?>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return _page(const [
                    Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ]);
                }
                final s = snapshot.data;
                if (s == null) {
                  return _page([
                    _message('기록을 불러오지 못했어요.\n잠시 후 다시 눌러 주세요.', retry: true),
                  ]);
                }
                if (s.total == 0) {
                  return _page([
                    _message('아직 도전한 미션이 없어요.\n미션을 하나 골라 시작해 보세요.'),
                  ]);
                }
                final time = _time(s);
                return _page([
                  _greeting(s),
                  _stamps(s),
                  ?time,
                  _hard(s),
                  _mode(s),
                  _detailButton(),
                ]);
              },
            ),
    );
  }
}
