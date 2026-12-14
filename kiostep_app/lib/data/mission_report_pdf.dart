import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'mission_report.dart';
import 'mission_repository.dart';

/// PDF에 넣는 한글 글꼴(Noto Sans KR, SIL OFL 1.1). assets/fonts/README.md 참고.
const reportFontRegular = 'assets/fonts/NotoSansKR-Regular.ttf';
const reportFontBold = 'assets/fonts/NotoSansKR-Bold.ttf';

/// 날짜별 미션 기록에 하나하나 적는 미션 수(최근 것부터). 넘는 것은 요약 표에만 들어간다.
const reportMaxDetail = 100;

const _ink = PdfColor.fromInt(0xFF242D43);
const _muted = PdfColor.fromInt(0xFF5A6373);
const _pen = PdfColor.fromInt(0xFF334E94);
const _penSoft = PdfColor.fromInt(0xFFEAF0FB);
const _green = PdfColor.fromInt(0xFF1E6B45);
const _greenSoft = PdfColor.fromInt(0xFFE6F2EA);
const _orange = PdfColor.fromInt(0xFFB5541A);
const _orangeSoft = PdfColor.fromInt(0xFFFBEDE2);
const _line = PdfColor.fromInt(0xFFD3D8E0);
const _paper = PdfColor.fromInt(0xFFF6F7F9);
const _white = PdfColor.fromInt(0xFFFFFFFF);
const _headerLight = PdfColor.fromInt(0xFFD5DFF5);

/// 글꼴 파일에 넣어 둔 글자인지. 없는 글자(이모지, 한자 등)는 빈 네모로 찍히므로 뺀다.
bool _inFont(int r) =>
    r == 0x0A ||
    (r >= 0x20 && r <= 0x7E) ||
    (r >= 0xA0 && r <= 0xFF) ||
    (r >= 0x2010 && r <= 0x2027) ||
    (r >= 0x2030 && r <= 0x203B) ||
    (r >= 0x2190 && r <= 0x2193) ||
    (r >= 0x3131 && r <= 0x318E) ||
    (r >= 0xAC00 && r <= 0xD7A3);

String _clean(String s) =>
    String.fromCharCodes(s.runes.where(_inFont))
        .replaceAll(RegExp(' {2,}'), ' ')
        .trim();

String _took(int sec) => MissionReport.took(sec);

/// 단계에 머문 시간. 1초가 안 되면 "1초"로 적는다.
String _stepTook(num sec) => _took(math.max(1, sec.round()));

/// 예) "오후 2:05"
String _clock(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${t.hour < 12 ? '오전' : '오후'} $hour:${t.minute.toString().padLeft(2, '0')}';
}

pw.Text _t(
  String text, {
  double size = 10,
  bool bold = false,
  PdfColor color = _ink,
  pw.TextAlign? align,
}) => pw.Text(
  _clean(text),
  textAlign: align,
  style: pw.TextStyle(
    fontSize: size,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    color: color,
    lineSpacing: 2,
  ),
);

/// 표의 한 칸. [left]가 아니면 가운데에 놓는다.
pw.Widget _cell(
  String text, {
  bool left = false,
  bool bold = false,
  PdfColor color = _ink,
}) => pw.Container(
  alignment: left ? pw.Alignment.centerLeft : pw.Alignment.center,
  padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
  child: _t(
    text,
    size: 9.5,
    bold: bold,
    color: color,
    align: left ? pw.TextAlign.left : pw.TextAlign.center,
  ),
);

/// 숫자 칸. 0보다 크면 주황색 굵은 글씨로 눈에 띄게 한다(실패, 실수).
pw.Widget _warnCell(int n) => n > 0
    ? _cell('$n번', bold: true, color: _orange)
    : _cell('0번', color: _muted);

const _border = pw.TableBorder(
  top: pw.BorderSide(color: _pen, width: 1),
  bottom: pw.BorderSide(color: _line, width: 0.6),
  horizontalInside: pw.BorderSide(color: _line, width: 0.6),
);

/// 머리 줄이 있는 표. 쪽을 넘어가면 머리 줄이 다시 나온다. [leftColumns]는 왼쪽에 붙이는 칸.
pw.Table _table({
  required List<String> head,
  required List<pw.TableRow> rows,
  required Map<int, pw.TableColumnWidth> widths,
  Set<int> leftColumns = const {0},
}) => pw.Table(
  columnWidths: widths,
  border: _border,
  defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
  children: [
    pw.TableRow(
      repeat: true,
      decoration: const pw.BoxDecoration(color: _penSoft),
      children: [
        for (var i = 0; i < head.length; i++)
          _cell(
            head[i],
            bold: true,
            color: _pen,
            left: leftColumns.contains(i),
          ),
      ],
    ),
    ...rows,
  ],
);

/// 번호가 붙은 작은 제목.
pw.Widget _heading(String text) => pw.Container(
  margin: const pw.EdgeInsets.only(top: 16, bottom: 7),
  child: pw.Row(
    children: [
      pw.Container(width: 3.5, height: 14, color: _pen),
      pw.SizedBox(width: 6),
      _t(text, size: 13, bold: true),
    ],
  ),
);

/// 표 위에 붙이는 작은 이름.
pw.Widget _caption(String text) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 4),
  child: _t(text, size: 10, bold: true, color: _muted),
);

/// 쪽이 바뀌어도 서로 떨어지지 않게 묶는다(제목과 그 아래 내용).
pw.Widget _together(List<pw.Widget> children) => pw.Inseparable(
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: children,
  ),
);

pw.Widget _note(String text) => pw.Padding(
  padding: const pw.EdgeInsets.only(top: 5),
  child: _t(text, size: 8.5, color: _muted),
);

/// 한눈에 보기의 숫자 한 칸.
pw.Widget _tile(String label, String value, String sub, {PdfColor? color}) =>
    pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: pw.BoxDecoration(
          color: _paper,
          border: pw.Border.all(color: _line, width: 0.6),
          borderRadius: pw.BorderRadius.circular(5),
        ),
        child: pw.Column(
          children: [
            _t(label, size: 8.5, color: _muted),
            pw.SizedBox(height: 3),
            _t(value, size: 15, bold: true, color: color ?? _ink),
            pw.SizedBox(height: 3),
            _t(sub, size: 8, color: _muted),
          ],
        ),
      ),
    );

/// 날짜별 미션 기록의 미션 한 건.
pw.Widget _missionRow(MissionRecord r) {
  final mistakes = MissionReport.mistakesOf(r);
  final wrong = [
    for (final s in r.steps)
      if (s.mistakes > 0) '${s.name} ${s.mistakes}번',
  ];
  final slowest = r.steps.isEmpty
      ? null
      : r.steps.reduce((a, b) => b.durationMs > a.durationMs ? b : a);
  final voiceTry = r.steps.fold(0, (s, step) => s + step.voiceTry);
  final voiceOk = r.steps.fold(0, (s, step) => s + step.voiceOk);
  final meta = [
    ?r.type?.label,
    ?r.placeName,
    ?r.inputMode?.label,
    '${_took(r.elapsedSec)} 걸림',
  ];
  final reason = r.failReason;
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 56,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _t(_clock(r.createdAt), size: 9.5, color: _muted),
              pw.SizedBox(height: 4),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2.5,
                ),
                decoration: pw.BoxDecoration(
                  color: r.success ? _greenSoft : _orangeSoft,
                  borderRadius: pw.BorderRadius.circular(3),
                ),
                child: _t(
                  r.success ? '성공' : '실패',
                  size: 9.5,
                  bold: true,
                  color: r.success ? _green : _orange,
                ),
              ),
            ],
          ),
        ),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _t(
                r.title ?? '${r.type?.label ?? '키오스크'} 미션',
                size: 10.5,
                bold: true,
              ),
              pw.SizedBox(height: 2),
              _t(meta.join(' · '), size: 9, color: _muted),
              if (r.goal != null) ...[
                pw.SizedBox(height: 2),
                _t('목표: ${r.goal}', size: 9, color: _muted),
              ],
              if (r.steps.isNotEmpty) ...[
                pw.SizedBox(height: 3),
                mistakes == 0
                    ? _t('실수 없음', size: 9.5, bold: true, color: _green)
                    : _t(
                        '실수 $mistakes번: ${wrong.join(', ')}',
                        size: 9.5,
                        bold: true,
                        color: _orange,
                      ),
                pw.SizedBox(height: 2),
                _t(
                  [
                    '가장 오래 걸린 단계: ${slowest!.name} '
                        '${_stepTook(slowest.durationMs / 1000)}',
                    if (voiceTry > 0) '말 $voiceTry번 중 $voiceOk번 알아들음',
                  ].join(' · '),
                  size: 9,
                  color: _muted,
                ),
              ],
              if (!r.success && reason != null && reason.isNotEmpty)
                pw.Container(
                  width: double.infinity,
                  margin: const pw.EdgeInsets.only(top: 4),
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    color: _orangeSoft,
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: _t('실패한 까닭: $reason', size: 9, color: _orange),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// 날짜별 미션 기록에서 하루를 여는 날짜 줄.
pw.Widget _dayBand(ReportDay day) => pw.Container(
  width: double.infinity,
  color: _penSoft,
  padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5),
  child: pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      _t(day.label, size: 11, bold: true, color: _pen),
      _t(
        '미션 ${day.total}번 · 성공 ${day.success}번 · '
        '실패 ${day.fail}번 · 실수 ${day.mistakes}번',
        size: 9,
        color: _pen,
      ),
    ],
  ),
);

/// 하루치 미션 기록. 날짜 줄은 첫 미션과 붙어 다니고, 미션 한 건은 쪽 사이에서 갈라지지 않는다.
List<pw.Widget> _dayBlocks(ReportDay day, List<MissionRecord> records) {
  pw.Widget box(MissionRecord r) => pw.Container(
    width: double.infinity,
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.6)),
    ),
    child: _missionRow(r),
  );
  return [
    pw.SizedBox(height: 9),
    _together([_dayBand(day), box(records.first)]),
    for (final r in records.skip(1)) pw.Inseparable(child: box(r)),
  ];
}

/// 미션 통계를 날짜별로 정리한 PDF 문서를 만든다(A5, 여러 쪽).
///
/// 차례: 한눈에 보기 → 날짜별 요약 → 어디서 실수하고 오래 걸렸는지 → 말로 할 때와 버튼으로 할 때
/// → 다음 연습 추천 → 날짜별 미션 기록. [regular]와 [bold]는 한글 글꼴 파일의 내용이다.
Future<Uint8List> buildMissionReportPdf(
  MissionReport report, {
  required ByteData regular,
  required ByteData bold,
  DateTime? now,
}) {
  final made = now ?? DateTime.now();
  final base = pw.Font.ttf(regular);
  final strong = pw.Font.ttf(bold);
  final days = report.days;
  final spots = report.spots;
  final worst = spots.where((s) => s.mistakes > 0).firstOrNull;
  final slowest = spots.isEmpty
      ? null
      : spots.reduce((a, b) => b.avgSec > a.avgSec ? b : a);

  // 날짜별 미션 기록: 최근 [reportMaxDetail]건까지만 하나하나 적는다.
  final skipped = math.max(0, report.total - reportMaxDetail);
  final detailFrom = skipped == 0 ? null : report.records[skipped].createdAt;

  final doc = pw.Document(
    title: '키오스크 연습 보고서',
    author: '키오스텝',
    theme: pw.ThemeData.withFont(
      base: base,
      bold: strong,
      italic: base,
      boldItalic: strong,
    ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.fromLTRB(26, 24, 26, 24),
      maxPages: 400,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.only(bottom: 5),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: _line, width: 0.6),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _t('키오스텝 · 키오스크 연습 보고서', size: 8.5, color: _muted),
                  _t('${report.name} 님', size: 8.5, color: _muted),
                ],
              ),
            ),
      footer: (context) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 10),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            _t(
              '만든 날 ${made.year}년 ${made.month}월 ${made.day}일',
              size: 8.5,
              color: _muted,
            ),
            _t(
              '${context.pageNumber} / ${context.pagesCount}',
              size: 8.5,
              color: _muted,
            ),
          ],
        ),
      ),
      build: (context) => [
        // 맨 위 제목
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.fromLTRB(16, 13, 16, 14),
          decoration: pw.BoxDecoration(
            color: _pen,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _t('키오스텝', size: 9.5, bold: true, color: _headerLight),
              pw.SizedBox(height: 3),
              _t('키오스크 연습 보고서', size: 20, bold: true, color: _white),
              pw.SizedBox(height: 5),
              _t(
                '${report.name} 님 · ${report.period} 기록 · 연습한 날 ${days.length}일',
                size: 10.5,
                color: _white,
              ),
            ],
          ),
        ),

        // 한눈에 보기
        pw.SizedBox(height: 10),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _tile('한 미션', '${report.total}번', '연습한 날 ${days.length}일'),
            pw.SizedBox(width: 6),
            _tile(
              '성공',
              '${report.success}번',
              '성공률 ${report.successRate}%',
              color: _green,
            ),
            pw.SizedBox(width: 6),
            _tile('평균 걸린 시간', _took(report.avgSec), '미션 한 번에'),
            pw.SizedBox(width: 6),
            _tile(
              '실수',
              '${report.mistakes}번',
              '한 번에 평균 ${(report.mistakes / report.total).toStringAsFixed(1)}번',
              color: report.mistakes > 0 ? _orange : _ink,
            ),
          ],
        ),
        pw.Container(
          width: double.infinity,
          margin: const pw.EdgeInsets.only(top: 8),
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: pw.BoxDecoration(
            color: _penSoft,
            borderRadius: pw.BorderRadius.circular(5),
          ),
          child: _t(report.headline, size: 11, bold: true, color: _pen),
        ),

        // 1. 날짜별 요약
        _heading('1. 날짜별 요약'),
        _table(
          head: const ['날짜', '미션', '성공', '실패', '평균 시간', '실수', '가장 힘들었던 곳'],
          widths: const {
            0: pw.FixedColumnWidth(72),
            1: pw.FixedColumnWidth(31),
            2: pw.FixedColumnWidth(31),
            3: pw.FixedColumnWidth(31),
            4: pw.FixedColumnWidth(54),
            5: pw.FixedColumnWidth(31),
            6: pw.FlexColumnWidth(),
          },
          leftColumns: const {0, 6},
          rows: [
            for (final day in days)
              pw.TableRow(
                children: [
                  _cell(day.label, left: true, bold: true),
                  _cell('${day.total}번'),
                  _cell('${day.success}번'),
                  _warnCell(day.fail),
                  _cell(_took(day.avgSec)),
                  _warnCell(day.mistakes),
                  _cell(switch (day.hardest) {
                    null => '-',
                    final s when s.mistakes > 0 =>
                      '${s.label} (실수 ${s.mistakes}번)',
                    final s => '실수 없음 (가장 오래: ${s.label})',
                  }, left: true),
                ],
              ),
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: _paper),
              children: [
                _cell('합계', left: true, bold: true),
                _cell('${report.total}번', bold: true),
                _cell('${report.success}번', bold: true),
                _cell('${report.total - report.success}번', bold: true),
                _cell(_took(report.avgSec), bold: true),
                _cell('${report.mistakes}번', bold: true),
                _cell('성공률 ${report.successRate}%', left: true, bold: true),
              ],
            ),
          ],
        ),
        _note('실수는 뒤로 간 것, 담은 것을 뺀 것, 미션과 다르게 고른 것을 센 횟수예요.'),

        // 2. 어디서 실수하고 오래 걸렸나요
        _together([
          _heading('2. 어디서 실수하고 오래 걸렸나요'),
          if (spots.isEmpty)
            _t('단계별 기록이 아직 없어요. 미션을 하면 여기에 정리돼요.', color: _muted)
          else
            pw.Container(
              width: double.infinity,
              margin: const pw.EdgeInsets.only(bottom: 9),
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: pw.BoxDecoration(
                color: worst == null ? _greenSoft : _orangeSoft,
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _t(
                    worst == null
                        ? '실수한 단계가 하나도 없어요.'
                        : "실수가 가장 많은 곳: ${worst.place}의 '${worst.step}' 단계 "
                              '(${worst.mistakes}번)',
                    size: 10,
                    bold: true,
                    color: worst == null ? _green : _orange,
                  ),
                  pw.SizedBox(height: 2),
                  _t(
                    "가장 오래 걸리는 곳: ${slowest!.place}의 '${slowest.step}' 단계 "
                    '(한 번에 평균 ${_stepTook(slowest.avgSec)})',
                    size: 10,
                  ),
                ],
              ),
            ),
          _caption('업종별'),
          _table(
            head: const ['업종', '미션', '성공', '성공률', '평균 시간', '실수'],
            widths: const {
              0: pw.FlexColumnWidth(),
              1: pw.FixedColumnWidth(50),
              2: pw.FixedColumnWidth(50),
              3: pw.FixedColumnWidth(54),
              4: pw.FixedColumnWidth(66),
              5: pw.FixedColumnWidth(50),
            },
            rows: [
              for (final p in report.places)
                pw.TableRow(
                  children: [
                    _cell(p.place, left: true, bold: true),
                    _cell('${p.total}번'),
                    _cell('${p.success}번'),
                    _cell('${p.successRate}%'),
                    _cell(_took(p.avgSec)),
                    _warnCell(p.mistakes),
                  ],
                ),
            ],
          ),
        ]),
        if (spots.isNotEmpty) ...[
          pw.SizedBox(height: 11),
          _caption('단계별 (실수가 많은 단계부터, 같으면 오래 걸린 단계부터)'),
          _table(
            head: const ['업종', '단계', '해 본 횟수', '실수', '한 번에 머문 시간'],
            widths: const {
              0: pw.FixedColumnWidth(78),
              1: pw.FlexColumnWidth(),
              2: pw.FixedColumnWidth(62),
              3: pw.FixedColumnWidth(44),
              4: pw.FixedColumnWidth(92),
            },
            leftColumns: const {0, 1},
            rows: [
              for (final s in spots)
                pw.TableRow(
                  children: [
                    _cell(s.place, left: true),
                    _cell(s.step, left: true, bold: s.mistakes > 0),
                    _cell('${s.tries}번'),
                    _warnCell(s.mistakes),
                    _cell('평균 ${_stepTook(s.avgSec)}'),
                  ],
                ),
            ],
          ),
        ],

        // 3. 말로 할 때와 버튼으로 할 때
        _together([
          _heading('3. 말로 할 때와 버튼으로 할 때'),
          _table(
            head: const ['방식', '미션', '성공', '성공률', '평균 시간', '실수'],
            widths: const {
              0: pw.FlexColumnWidth(),
              1: pw.FixedColumnWidth(50),
              2: pw.FixedColumnWidth(50),
              3: pw.FixedColumnWidth(54),
              4: pw.FixedColumnWidth(66),
              5: pw.FixedColumnWidth(50),
            },
            rows: [
              for (final m in report.modes)
                pw.TableRow(
                  children: m.total == 0
                      ? [
                          _cell(m.mode.label, left: true, bold: true),
                          _cell('0번', color: _muted),
                          for (var i = 0; i < 4; i++) _cell('-', color: _muted),
                        ]
                      : [
                          _cell(m.mode.label, left: true, bold: true),
                          _cell('${m.total}번'),
                          _cell('${m.success}번'),
                          _cell('${m.successRate}%'),
                          _cell(_took(m.avgSec)),
                          _warnCell(m.mistakes),
                        ],
                ),
            ],
          ),
          if (report.voiceTry > 0)
            _note(
              '말로 할 때 모두 ${report.voiceTry}번 말했고, '
              '그중 ${report.voiceOk}번을 앱이 알아들었어요.',
            ),
        ]),

        // 4. 다음 연습 추천
        _together([
          _heading('4. 다음 연습 추천'),
          for (final (i, tip) in report.tips.indexed)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 14,
                    child: _t('${i + 1}.', size: 10.5, bold: true, color: _pen),
                  ),
                  pw.Expanded(child: _t(tip, size: 10.5)),
                ],
              ),
            ),
        ]),

        // 5. 날짜별 미션 기록
        _together([
          _heading('5. 날짜별 미션 기록'),
          _t(
            skipped == 0
                ? '최근 날짜부터, 그날 한 미션을 시간 순서로 적었어요.'
                : '최근 날짜부터 최근 $reportMaxDetail건을 적었어요. '
                      '그 앞의 $skipped건은 위 요약 표에만 들어 있어요.',
            size: 9,
            color: _muted,
          ),
        ]),
        for (final day in days)
          if (detailFrom == null ||
              !day.records.last.createdAt.isBefore(detailFrom))
            ..._dayBlocks(day, [
              for (final r in day.records)
                if (detailFrom == null || !r.createdAt.isBefore(detailFrom)) r,
            ]),
      ],
    ),
  );
  return doc.save();
}
