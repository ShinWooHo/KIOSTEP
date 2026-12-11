import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/auth_repository.dart';
import '../../data/mission_report.dart';
import '../../data/mission_repository.dart';
import '../../widgets/mission_report_pages.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/stat_widgets.dart';

/// 보고서 사진([pages])과 한 줄 글([text])을 다른 앱으로 보낸다.
typedef ReportSharer = Future<void> Function(List<Uint8List> pages, String text);

/// 휴대폰의 '공유' 창을 띄운다. 거기서 카카오톡을 고르면 사진 세 장이 간다.
Future<void> shareReportImages(List<Uint8List> pages, String text) async {
  final names = [
    for (var i = 0; i < pages.length; i++) 'kiostep_report_${i + 1}.png',
  ];
  await SharePlus.instance.share(
    ShareParams(
      files: [
        for (var i = 0; i < pages.length; i++)
          XFile.fromData(pages[i], mimeType: 'image/png', name: names[i]),
      ],
      fileNameOverrides: names,
      text: text,
    ),
  );
}

/// 미션 통계를 사진 세 장짜리 보고서로 만들어 카카오톡 등으로 보내는 화면.
///
/// 1쪽은 요약(성공률, 실수가 많았던 곳, 오래 걸린 단계), 2쪽은 걸린 시간 변화와 추천,
/// 3쪽은 미션별 기록이다. 한 장이 휴대폰 화면 하나 길이이고, 화면에 보이는 그대로 사진이 된다.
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

  /// 사진으로 만들 세 쪽.
  final _pageKeys = [GlobalKey(), GlobalKey(), GlobalKey()];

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

  /// 화면에 그려진 한 쪽을 PNG 사진으로 만든다(가로 1080픽셀).
  Future<Uint8List> _capture(GlobalKey key) async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _send() async {
    final report = _report;
    if (report == null || _sending) return;
    setState(() => _sending = true);
    try {
      final pages = [for (final key in _pageKeys) await _capture(key)];
      await (widget.sharer ?? shareReportImages)(pages, report.shareText);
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

  /// 보고서 한 쪽. 화면 너비에 맞춰 줄이거나 키워 보여 주지만, 사진은 늘 같은 크기로 나온다.
  Widget _page(GlobalKey key, Widget page) => Padding(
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
          child: FittedBox(
            fit: BoxFit.fitWidth,
            child: RepaintBoundary(key: key, child: page),
          ),
        ),
      ),
    ),
  );

  Widget _preview(MissionReport report) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: RecordText(
            '아래 사진 세 장이 그대로 가요. 보내기를 누르고 카카오톡을 골라 주세요.',
            style: TextStyle(
              fontSize: 19,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: NotebookPaper.ink,
            ),
          ),
        ),
        _page(_pageKeys[0], ReportSummaryPage(report: report)),
        _page(_pageKeys[1], ReportTrendPage(report: report)),
        _page(_pageKeys[2], ReportMissionsPage(report: report)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final member = _member;
    final report = _report;
    return RecordPage(
      title: '통계 보내기',
      guide: '미션 통계를 사진으로 만들어 카카오톡으로 보내요.',
      bottom: report == null
          ? null
          : ElevatedButton.icon(
              onPressed: _sending ? null : _send,
              icon: const Icon(Icons.send),
              label: Text(_sending ? '사진을 만드는 중이에요' : '카카오톡으로 보내기'),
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
