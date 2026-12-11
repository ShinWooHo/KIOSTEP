import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/auth_repository.dart';
import '../../data/mission_report.dart';
import '../../data/mission_report_pdf.dart';
import '../../data/mission_repository.dart';
import '../../widgets/mission_report_pages.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/stat_widgets.dart';

/// 보고서 PDF([pdf], 파일 이름 [fileName])와 한 줄 글([text])을 다른 앱으로 보낸다.
typedef ReportSharer = Future<void> Function(
  Uint8List pdf,
  String fileName,
  String text,
);

/// 휴대폰의 '공유' 창을 띄운다. 거기서 카카오톡을 고르면 PDF 문서가 간다.
Future<void> shareReportPdf(Uint8List pdf, String fileName, String text) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(pdf, mimeType: 'application/pdf', name: fileName)],
      fileNameOverrides: [fileName],
      text: text,
    ),
  );
}

/// 미션 통계를 PDF 문서로 정리해 카카오톡 등으로 보내는 화면.
///
/// 화면에는 요약 세 장을 미리 보여 주고, 보내기를 누르면 날짜별 요약, 실수가 많았던 곳,
/// 말로 할 때와 버튼으로 할 때, 추천, 날짜별 미션 기록을 담은 PDF([buildMissionReportPdf])를 만든다.
class MissionReportScreen extends StatefulWidget {
  const MissionReportScreen({super.key, this.repository, this.sharer});

  /// 테스트에서 가짜 서버를 넣을 때 쓴다. 없으면 진짜 서버.
  final MissionRepository? repository;

  /// 테스트에서 보내기를 가로챌 때 쓴다. 없으면 휴대폰의 공유 창.
  final ReportSharer? sharer;

  @override
  State<MissionReportScreen> createState() => _MissionReportScreenState();
}

class _MissionReportScreenState extends State<MissionReportScreen> {
  final Member? _member = AuthRepository.current;
  late final MissionRepository _repo = widget.repository ?? MissionRepository();

  Future<List<MissionRecord>?>? _records;
  MissionReport? _report;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final member = _member;
    if (member == null) return;
    setState(() {
      _report = null;
      _records = _repo.fetchResults(member.memberId).then((records) {
        if (mounted && records != null && records.isNotEmpty) {
          setState(() {
            _report = MissionReport.from(records, name: member.name);
          });
        }
        return records;
      });
    });
  }

  Future<void> _send() async {
    final report = _report;
    if (report == null || _sending) return;
    setState(() => _sending = true);
    try {
      final now = DateTime.now();
      final pdf = await buildMissionReportPdf(
        report,
        regular: await rootBundle.load(reportFontRegular),
        bold: await rootBundle.load(reportFontBold),
        now: now,
      );
      String two(int n) => n.toString().padLeft(2, '0');
      await (widget.sharer ?? shareReportPdf)(
        pdf,
        'kiostep_report_${now.year}${two(now.month)}${two(now.day)}.pdf',
        report.shareText,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('보내지 못했어요. 잠시 후 다시 눌러 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _message(String text, {bool retry = false}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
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

  /// 요약 한 장. 화면 너비에 맞춰 줄이거나 키워 보여 준다.
  Widget _page(Widget page) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(fit: BoxFit.fitWidth, child: page),
        ),
      ),
    ),
  );

  /// PDF 문서에 무엇이 담기는지 알려 주는 상자.
  Widget _contents(MissionReport report) {
    const style = TextStyle(
      fontSize: 18,
      height: 1.45,
      color: NotebookPaper.ink,
    );
    final lines = [
      '날짜별 요약 (연습한 날 ${report.days.length}일)',
      '어디서 실수하고 오래 걸렸는지',
      '말로 할 때와 버튼으로 할 때',
      '다음 연습 추천',
      '날짜별 미션 기록 (미션 ${report.total}번)',
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF1F8),
        border: Border.all(color: const Color(0xFFBECBE1)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const RecordText(
            'PDF 문서에 담기는 내용',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: NotebookPaper.ink,
            ),
          ),
          const SizedBox(height: 6),
          for (final (i, line) in lines.indexed)
            RecordText('${i + 1}. $line', style: style),
        ],
      ),
    );
  }

  Widget _preview(MissionReport report) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: RecordText(
            '보내기를 누르면 날짜별로 정리한 PDF 문서가 만들어져요. 카카오톡을 골라 보내 주세요.',
            style: TextStyle(
              fontSize: 19,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: NotebookPaper.ink,
            ),
          ),
        ),
        _contents(report),
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: RecordText(
            '아래는 화면으로 보는 요약이에요.',
            style: TextStyle(fontSize: 17, color: NotebookPaper.mutedInk),
          ),
        ),
        _page(ReportSummaryPage(report: report)),
        _page(ReportTrendPage(report: report)),
        _page(ReportMissionsPage(report: report)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final member = _member;
    final report = _report;
    return RecordPage(
      title: '통계 보내기',
      guide: '미션 통계를 PDF 문서로 정리해 카카오톡으로 보내요.',
      bottom: report == null
          ? null
          : ElevatedButton.icon(
              onPressed: _sending ? null : _send,
              icon: const Icon(Icons.send),
              label: Text(_sending ? 'PDF를 만드는 중이에요' : '카카오톡으로 보내기'),
            ),
      body: member == null
          ? _message('로그인하고 미션을 하면\n통계를 보낼 수 있어요.')
          : FutureBuilder<List<MissionRecord>?>(
              future: _records,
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
                if (records.isEmpty || report == null) {
                  return _message('아직 보낼 미션 기록이 없어요.\n미션을 하나 하고 다시 와 주세요.');
                }
                return _preview(report);
              },
            ),
    );
  }
}
