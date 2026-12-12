import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/mission_models.dart';
import '../data/mission_report.dart';
import '../data/mission_repository.dart';

/// 요약 한 장의 가로 길이(논리 픽셀). 화면 너비에 맞춰 줄이거나 키워 보여 준다.
const double reportPageWidth = 360;

const _ink = Color(0xFF242D43);
const _muted = Color(0xFF5A6373);
const _pen = Color(0xFF334E94);
const _penSoft = Color(0xFFEAF0FB);
const _green = Color(0xFF1E6B45);
const _greenSoft = Color(0xFFE6F2EA);
const _orange = Color(0xFFB5541A);
const _orangeSoft = Color(0xFFEFEFEF);
const _failSoft = Color(0xFFFBEDE4);
const _graySoft = Color(0xFFF4F5F7);
const _line = Color(0xFFDDE1E7);
const _track = Color(0xFFEDEFF2);

/// 걸린 시간 글자. 예) "1분 27초", "45초"
String _took(int sec) {
  if (sec < 60) return '$sec초';
  final rest = sec % 60;
  return rest == 0 ? '${sec ~/ 60}분' : '${sec ~/ 60}분 $rest초';
}

/// 단계에 머문 시간 글자. 1초가 안 되면 "1초"로 적는다.
String _stepTook(int ms) => _took(math.max(1, (ms / 1000).round()));

/// 예) "12월 7일 오후 2:05"
String _whenText(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '${t.month}월 ${t.day}일 ${t.hour < 12 ? '오전' : '오후'} $hour:$minute';
}

/// 보고서 한 쪽의 틀: 흰 종이, 맨 위 파란 머리, 맨 아래 꼬리.
/// 어느 휴대폰에서나 같은 모양이 되도록 글씨 크기 설정을 따르지 않는다.
class _ReportSheet extends StatelessWidget {
  const _ReportSheet({
    required this.report,
    required this.heading,
    required this.page,
    required this.children,
  });

  final MissionReport report;
  final String heading;
  final String page;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      // 앱의 글꼴은 그대로 물려받고 크기와 색만 정한다.
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w400,
          color: _ink,
        ),
        child: Container(
          width: reportPageWidth,
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: _pen,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '키오스텝 연습 보고서',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFCBD7F2),
                            ),
                          ),
                        ),
                        Text(
                          page,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFFCBD7F2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      heading,
                      style: const TextStyle(
                        fontSize: 21,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    if (report.period.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${report.period} 기록',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFFE2E9F8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 2, 20, 12),
                child: Text(
                  '키오스텝 · 키오스크 연습 앱',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF8A919D)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 작은 제목 + 내용 한 묶음.
class _Section extends StatelessWidget {
  const _Section({required this.title, this.note, required this.child});

  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(width: 4, height: 16, color: _pen),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (note != null)
                Text(
                  note!,
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
            ],
          ),
          const SizedBox(height: 9),
          child,
        ],
      ),
    );
  }
}

/// 가로 막대 한 줄: 이름 | 막대 | 값.
class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String value;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          SizedBox(
            width: 126,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Stack(
                children: [
                  Container(height: 12, color: _track),
                  FractionallySizedBox(
                    widthFactor: fraction.clamp(0.04, 1.0),
                    child: Container(height: 12, color: color),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 54,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 보고서 1쪽: 요약.
/// 한 줄 요약, 숫자 넷, 실수가 많았던 곳, 오래 걸린 단계.
/// 세 쪽 모두 휴대폰 화면 하나에 들어오는 길이로 만든다.
class ReportSummaryPage extends StatelessWidget {
  const ReportSummaryPage({super.key, required this.report});

  final MissionReport report;

  Widget _metric(String label, String value, String? note, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
        decoration: BoxDecoration(
          border: Border.all(color: _line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12.5, color: _muted)),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  if (note != null)
                    TextSpan(
                      text: '  $note',
                      style: const TextStyle(fontSize: 12.5, color: _muted),
                    ),
                ],
              ),
              style: const TextStyle(height: 1.25),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(String text) => Text(
    text,
    style: const TextStyle(fontSize: 14, color: _muted),
  );

  @override
  Widget build(BuildContext context) {
    final r = report;
    final mostMistakes = r.mistakeSpots.fold(
      1,
      (m, s) => math.max(m, s.mistakes),
    );
    final slowest = r.slowSteps.fold(1.0, (m, s) => math.max(m, s.avgSec));
    return _ReportSheet(
      report: r,
      heading: '${r.name} 님의 연습 결과',
      page: '요약 1',
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: _penSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            r.headline,
            style: const TextStyle(
              fontSize: 16,
              height: 1.4,
              fontWeight: FontWeight.w800,
              color: _pen,
            ),
          ),
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _metric('도전한 미션', '${r.total}번', null, _ink),
              const SizedBox(width: 8),
              _metric('성공', '${r.success}번', '성공률 ${r.successRate}%', _green),
            ],
          ),
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _metric('평균 걸린 시간', _took(r.avgSec), null, _ink),
              const SizedBox(width: 8),
              _metric(
                '실수',
                '${r.mistakes}번',
                null,
                r.mistakes == 0 ? _green : _orange,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Section(
          title: '실수가 많았던 곳',
          note: '업종 · 단계',
          child: r.mistakeSpots.isEmpty
              ? _empty('기록된 실수가 없어요. 아주 잘했어요!')
              : Column(
                  children: [
                    for (final s in r.mistakeSpots)
                      _BarRow(
                        label: s.label,
                        value: '${s.mistakes}번',
                        fraction: s.mistakes / mostMistakes,
                        color: _orange,
                      ),
                  ],
                ),
        ),
        _Section(
          title: '오래 걸린 단계',
          note: '한 번에 걸린 평균 시간',
          child: r.slowSteps.isEmpty
              ? _empty('단계별 기록이 아직 없어요.')
              : Column(
                  children: [
                    for (final s in r.slowSteps)
                      _BarRow(
                        label: s.label,
                        value: _took(math.max(1, s.avgSec.round())),
                        fraction: s.avgSec / slowest,
                        color: _pen,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// 보고서 2쪽: 걸린 시간 변화, 말로 할 때·누를 때, 다음 연습 추천.
class ReportTrendPage extends StatelessWidget {
  const ReportTrendPage({super.key, required this.report});

  final MissionReport report;

  /// 걸린 시간 변화: 업종별로 묶고 미션마다 한 줄(성공은 초록, 실패는 주황).
  /// 실패한 미션은 실수한 단계와 실패한 까닭을 밑에 적고,
  /// 묶음 끝에 그 업종에서 성공한 미션끼리 견준 한 줄을 적는다.
  Widget _trend() {
    final longest = report.trend.fold(1, (m, r) => math.max(m, r.elapsedSec));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, g) in report.timeGroups.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  g.place,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${g.total}번 중 ${g.success}번 성공',
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
            ],
          ),
          for (final r in g.records) _timeRow(r, longest),
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
            decoration: BoxDecoration(
              color: g.canCompare ? _penSoft : _graySoft,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              g.change,
              style: TextStyle(
                fontSize: 13,
                fontWeight: g.canCompare ? FontWeight.w800 : FontWeight.w500,
                color: g.canCompare ? _pen : _muted,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 미션 한 줄: 날짜, 이름·매장, 걸린 시간·결과, 시간 막대.
  Widget _timeRow(MissionRecord r, int longest) {
    final color = r.success ? _green : _orange;
    final steps = MissionReport.mistakeStepsOf(r);
    final reason = r.failReason?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '${r.createdAt.month}월 ${r.createdAt.day}일',
                style: const TextStyle(fontSize: 12.5, color: _muted),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  MissionReport.nameOf(r),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${_took(r.elapsedSec)} · ${r.success ? '성공' : '실패'}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Stack(
              children: [
                Container(height: 6, color: _track),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (r.elapsedSec / longest).clamp(0.04, 1.0),
                  child: Container(height: 6, color: color),
                ),
              ],
            ),
          ),
          if (!r.success && (steps.isNotEmpty || reason.isNotEmpty)) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
              decoration: BoxDecoration(
                color: _failSoft,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    if (steps.isNotEmpty)
                      TextSpan(
                        text: '${steps.join(' · ')} 단계',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    if (steps.isNotEmpty && reason.isNotEmpty)
                      const TextSpan(text: '  '),
                    if (reason.isNotEmpty) TextSpan(text: reason),
                  ],
                ),
                style: const TextStyle(fontSize: 12.5, color: _orange),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _mode(ReportMode m) {
    final used = m.total > 0;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: used ? _penSoft : const Color(0xFFF4F5F7),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(m.mode.icon, size: 17, color: used ? _pen : _muted),
                const SizedBox(width: 5),
                Text(
                  m.mode.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: used ? _pen : _muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (!used)
              const Text(
                '아직 해 보지 않았어요',
                style: TextStyle(fontSize: 13, color: _muted),
              )
            else ...[
              Text(
                '${m.total}번 중 ${m.success}번 성공',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '평균 ${_took(m.avgSec)}\n실수 ${m.mistakes}번',
                style: const TextStyle(fontSize: 13, color: _muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = report;
    return _ReportSheet(
      report: r,
      heading: '시간 변화와 추천',
      page: '요약 2',
      children: [
        _Section(
          title: '걸린 시간 변화',
          note: '최근 ${r.trend.length}번 · 업종별',
          child: _trend(),
        ),
        _Section(
          title: '말로 할 때 · 누를 때',
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _mode(r.modeOf(InputMode.voice)),
                const SizedBox(width: 8),
                _mode(r.modeOf(InputMode.touch)),
              ],
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: _greenSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.lightbulb_outline, size: 18, color: _green),
                  SizedBox(width: 5),
                  Text(
                    '다음 연습 추천',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final tip in r.tips)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(color: _green)),
                      Expanded(
                        child: Text(tip, style: const TextStyle(fontSize: 14)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 보고서 3쪽: 미션별 기록.
/// 미션마다 제목·가게, 성공/실패, 날짜·시각, 걸린 시간, 방식, 실수 횟수,
/// 실패한 까닭, 단계별 시간과 실수(실수한 단계는 주황색).
class ReportMissionsPage extends StatelessWidget {
  const ReportMissionsPage({super.key, required this.report});

  final MissionReport report;

  Widget _badge(bool success) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: success ? _greenSoft : _orangeSoft,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      success ? '성공' : '실패',
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: success ? _green : _orange,
      ),
    ),
  );

  Widget _chip(MissionRecordStep s) {
    final wrong = s.mistakes > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: wrong ? _orangeSoft : const Color(0xFFF2F4F7),
        border: wrong ? Border.all(color: _orange) : null,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: s.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: ' ${_stepTook(s.durationMs)}'),
            if (wrong)
              TextSpan(
                text: ' · 실수 ${s.mistakes}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
          ],
        ),
        style: TextStyle(fontSize: 12.5, color: wrong ? _orange : _ink),
      ),
    );
  }

  Widget _card(MissionRecord r) {
    final mistakes = MissionReport.mistakesOf(r);
    final where = [
      if (r.placeName != null && r.placeName!.isNotEmpty) r.placeName!,
      if (r.type != null) r.type!.label,
    ].join(' · ');
    final facts = [
      _took(r.elapsedSec),
      if (r.inputMode != null)
        r.inputMode == InputMode.voice ? '말로' : '눌러서',
      '실수 $mistakes번',
    ].join(' · ');
    final reason = r.failReason?.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        border: Border.all(color: r.success ? _line : const Color(0xFFE7C4A8)),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  r.title ?? r.type?.label ?? '미션',
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _badge(r.success),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [if (where.isNotEmpty) where, _whenText(r.createdAt)].join(' · '),
            style: const TextStyle(fontSize: 12.5, color: _muted),
          ),
          const SizedBox(height: 3),
          Text(
            facts,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          if (!r.success && reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
              decoration: BoxDecoration(
                color: _orangeSoft,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                reason,
                style: const TextStyle(fontSize: 13, color: _orange),
              ),
            ),
          ],
          if (r.steps.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [for (final s in r.steps) _chip(s)],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = report;
    return _ReportSheet(
      report: r,
      heading: '미션별 기록',
      page: '요약 3',
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '최근에 한 미션 ${r.latest.length}개 · 주황색은 실수한 단계',
            style: const TextStyle(fontSize: 13, color: _muted),
          ),
        ),
        for (final record in r.latest) _card(record),
        if (r.moreCount > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '외 ${r.moreCount}개 미션',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _muted,
              ),
            ),
          ),
      ],
    );
  }
}
