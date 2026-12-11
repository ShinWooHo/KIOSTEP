import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_tracker.dart';
import '../../data/models.dart';
import '../../data/train_repository.dart';
import '../../widgets/practice_tone.dart';
import 'train_people_screen.dart';
import 'train_kiosk.dart';

/// 기차 키오스크 3단계: 열차 종류(빠른 열차 / 보통 열차) 고르기.
class TrainKindScreen extends StatefulWidget {
  const TrainKindScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<TrainKindScreen> createState() => _TrainKindScreenState();
}

class _TrainKindScreenState extends State<TrainKindScreen> {
  /// 그날 열차를 종류별로 나눈 것. 불러오는 중이면 null.
  Map<TrainKind, List<Train>>? _byKind;

  TrainBookingDraft get _draft => widget.draft;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final trains = await trainRepository.fetchTrains(
      from: _draft.departure!,
      to: _draft.arrival!,
      date: _draft.date!,
    );
    if (!mounted) return;
    setState(() {
      _byKind = {
        TrainKind.fast: trains.where((t) => t.isFast).toList(),
        TrainKind.normal: trains.where((t) => !t.isFast).toList(),
      };
    });
  }

  /// 고를 수 있는지. 그날 이 종류만 없으면 못 고른다.
  /// (시간표가 통째로 비었으면 연습이 막히지 않게 둘 다 고를 수 있게 둔다.)
  bool _canPick(TrainKind kind) {
    final byKind = _byKind;
    if (byKind == null) return false;
    final none = byKind.values.every((l) => l.isEmpty);
    return none || byKind[kind]!.isNotEmpty;
  }

  /// 카드 아래 안내 줄.
  List<String> _infoLines(TrainKind kind) {
    final byKind = _byKind;
    if (byKind == null) return ['열차 정보를 불러오는 중이에요'];
    final trains = byKind[kind]!;
    if (trains.isEmpty) return ['이날은 이 열차가 없어요'];
    final avg = trains.map((t) => t.minutes).reduce((a, b) => a + b) / trains.length;
    final minutes = (avg / 10).round() * 10;
    final cheapest =
    trains.map((t) => t.adultPrice).reduce((a, b) => a < b ? a : b);
    return [
      '${_draft.arrival!.name}까지 약 ${durationText(minutes)}',
      '요금 ${won(cheapest)}부터 (어른 1명)',
    ];
  }

  void _pick(TrainKind kind) {
    sayChoice(context, kind.label);
    // 고른 종류를 다른 종류로 바꾸면 실수로 센다.
    final before = _draft.kind;
    if (before != null && before != kind) missionTracker.mistake();
    setState(() => _draft.kind = kind);
  }

  /// 다음 화면: 인원 고르기.
  void _goNext() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TrainPeopleScreen(draft: _draft),
    ));
  }

  Future<bool> _onVoice(String heard) async {
    TrainKind? kind;
    if (VoiceMatch.hasAny(heard, ['빠른', 'KTX', 'ktx', '케이티엑스', '고속'])) {
      kind = TrainKind.fast;
    } else if (VoiceMatch.hasAny(
        heard, ['보통', '무궁화', '새마을', 'ITX', 'itx', '아이티엑스', '느린', '일반'])) {
      kind = TrainKind.normal;
    }
    if (kind == null) return false;
    if (!_canPick(kind)) {
      sayChoice(context, '', sentence: '이날은 ${kind.label}가 없어요.');
      return true;
    }
    _pick(kind);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final kind = _draft.kind;
    return TrainKioskScaffold(
      guide: '어떤 열차를 타시나요? 빠른 열차와 보통 열차 중에 골라 주세요.',
      step: 3,
      summary: trainSummary(_draft, 3),
      layout: _draft.layout,
      onVoice: _onVoice,
      onConfirm: kind == null ? null : _goNext,
      bottom: TrainConfirmButton(
        label: '${kind?.label ?? ''} · 확인',
        waitingLabel: '열차 종류를 골라 주세요',
        onPressed: kind == null ? null : _goNext,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final k in TrainKind.values) ...[
              _KindCard(
                kind: k,
                lines: _infoLines(k),
                selected: kind == k,
                onPressed: _canPick(k) ? () => _pick(k) : null,
              ),
              const SizedBox(height: 14),
            ],
            const Text(
              '빠른 열차는 빨리 가는 대신 요금이 비싸요. 보통 열차는 오래 걸리지만 요금이 싸요.',
              style: TextStyle(fontSize: 17, height: 1.5, color: ToneColors.mutedInk),
            ),
          ],
        ),
      ),
    );
  }
}

/// 열차 종류 큰 카드. 고르면 옅은 파랑 바탕, 파랑 테두리에 "선택함".
class _KindCard extends StatelessWidget {
  const _KindCard({
    required this.kind,
    required this.lines,
    required this.selected,
    required this.onPressed,
  });

  final TrainKind kind;
  final List<String> lines;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tone = trainTone(context);
    final primary = tone.accent;
    final fast = kind == TrainKind.fast;
    final enabled = onPressed != null;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(16),
          alignment: Alignment.topLeft,
          backgroundColor: selected ? tone.fill : trainCardFill,
          foregroundColor: ToneColors.ink,
          disabledForegroundColor: trainOffInk,
          disabledBackgroundColor: trainOffFill,
          side: BorderSide(
            color: !enabled
                ? trainOffLine
                : (selected ? primary : tone.border),
            width: selected ? 2.5 : 1.2,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        onPressed: onPressed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: !enabled
                        ? trainOffLine
                        : (fast ? primary : const Color(0xFFA65800)),
                  ),
                  child: Icon(
                    fast ? Icons.train : Icons.directions_railway,
                    size: 30,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kind.label,
                        style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        kind.examples,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.normal,
                          color: ToneColors.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      '선택함',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (final line in lines)
              Text(
                line,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.normal),
              ),
          ],
        ),
      ),
    );
  }
}
