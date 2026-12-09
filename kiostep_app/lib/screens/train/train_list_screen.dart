import 'package:material_ui/material_ui.dart';

import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_tracker.dart';
import '../../data/models.dart';
import '../../data/train_repository.dart';
import 'train_kiosk.dart';
import 'train_pay_screen.dart';

const Color _mutedColor = Color(0xFF4A5160);

/// 열차 한 줄 높이와 간격.
const double _rowH = 80;
const double _gap = 8;

/// "10:28" → "10시 28분", "11:00" → "11시"
String _spokenTime(String hhmm) {
  final p = hhmm.split(':');
  final h = int.parse(p[0]);
  final m = int.parse(p[1]);
  return m == 0 ? '$h시' : '$h시 $m분';
}

/// 기차 키오스크 5단계: 열차와 자리(일반실 / 특실) 고르기.
class TrainListScreen extends StatefulWidget {
  const TrainListScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<TrainListScreen> createState() => _TrainListScreenState();
}

class _TrainListScreenState extends State<TrainListScreen> {
  /// 고른 종류의 열차(오늘이면 이미 떠난 열차는 뺀다). 불러오는 중이면 null.
  List<Train>? _trains;
  int _page = 0;

  /// 마지막으로 그린 쪽 정보. 말로 쪽을 넘기거나 열차를 찾을 때 쓴다.
  int _perPage = 4;
  int _pageCount = 1;

  TrainBookingDraft get _draft => widget.draft;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await trainRepository.fetchTrains(
      from: _draft.departure!,
      to: _draft.arrival!,
      date: _draft.date!,
    );
    if (!mounted) return;
    final kind = _draft.kind;
    final now = DateTime.now();
    final date = _draft.date!;
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final nowText =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final list = all
        .where((t) => kind == null || (kind == TrainKind.fast) == t.isFast)
        .where((t) => !isToday || t.departTime.compareTo(nowText) > 0)
        .toList();
    setState(() {
      _trains = list;
      if (!list.any((t) => t.id == _draft.train?.id)) _draft.train = null;
    });
    if (list.isEmpty) {
      sayChoice(context, '',
          sentence: '이날은 더 탈 수 있는 열차가 없어요. 다른 날짜를 골라 주세요.');
    }
  }

  List<Train> _shown(List<Train> trains) =>
      trains.skip(_page * _perPage).take(_perPage).toList();

  /// 그 자리를 고를 수 있는지(매진이 아니고, 특실이면 특실이 있는 열차).
  bool _canPick(Train t, SeatClass seat) => seat == SeatClass.normal
      ? !t.isSoldOut
      : t.hasSpecial && !t.specialSoldOut;

  /// 열차와 자리를 고른다. 말로 골랐으면([reveal]) 그 열차가 보이는 쪽으로 넘긴다.
  void _pick(Train t, SeatClass seat, {bool reveal = false}) {
    final type = t.type.replaceAll(RegExp(r'\(.*?\)'), '');
    sayChoice(context, '${_spokenTime(t.departTime)} 출발 $type ${seat.label}');
    // 고른 열차나 자리를 다른 것으로 바꾸면 실수로 센다.
    final before = _draft.train;
    if (before != null && (before.id != t.id || _draft.seatClass != seat)) {
      missionTracker.mistake();
    }
    setState(() {
      _draft.train = t;
      _draft.seatClass = seat;
      if (reveal) _page = _trains!.indexOf(t) ~/ _perPage;
    });
  }

  /// 다음 화면: 결제(고른 내용 확인 → 카드 / 현금).
  void _goNext() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TrainPayScreen(draft: _draft),
    ));
  }

  /// 날짜 화면까지 돌아간다(열차 목록 → 인원 → 종류 → 날짜, 세 번 뒤로).
  void _backToDate() {
    sayChoice(context, '다른 날짜 고르기');
    final nav = Navigator.of(context);
    for (var i = 0; i < 3; i++) {
      nav.pop();
    }
  }

  Future<bool> _onVoice(String heard) async {
    final trains = _trains;
    if (trains == null || trains.isEmpty) return false;
    final to = pageFromVoice(heard, _page, _pageCount);
    if (to != null) {
      sayPageTurn(context, _page, to);
      setState(() => _page = to);
      return true;
    }
    final seat =
    VoiceMatch.hasAny(heard, ['특실']) ? SeatClass.special : SeatClass.normal;
    // "두 번째"는 지금 쪽에서, 시각·번호는 전체에서 찾는다.
    var t = VoiceMatch.train(heard, _shown(trains)) ??
        VoiceMatch.train(heard, trains);
    if (t == null && VoiceMatch.hasAny(heard, ['특실', '일반실'])) {
      t = _draft.train; // 열차는 그대로, 자리만 바꾼다
    }
    if (t == null) return false;
    if (!_canPick(t, seat)) {
      final why = seat == SeatClass.special && !t.hasSpecial ? '없어요' : '매진이에요';
      sayChoice(context, '',
          sentence: '그 열차 ${seat.label}은 $why. 다른 열차를 골라 주세요.');
      return true;
    }
    _pick(t, seat, reveal: true);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final picked = _draft.train;
    final trains = _trains;
    return TrainKioskScaffold(
      guide: '타실 열차와 자리를 골라 주세요. 일반실이나 특실을 누르면 돼요.',
      step: 5,
      summary: trainSummary(_draft, 5),
      onVoice: _onVoice,
      onConfirm: picked == null ? null : _goNext,
      bottom: TrainConfirmButton(
        label: picked == null
            ? ''
            : '${picked.label} · ${_draft.seatClass.label} · 확인',
        waitingLabel: '열차와 자리를 골라 주세요',
        onPressed: picked == null ? null : _goNext,
      ),
      body: trains == null
          ? const Center(child: CircularProgressIndicator())
          : trains.isEmpty
          ? _empty()
          : Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: LayoutBuilder(builder: _trainArea),
      ),
    );
  }

  /// 열차 줄 + 쪽 넘기기. 남은 높이에 들어가는 만큼만(최대 4줄) 그린다.
  Widget _trainArea(BuildContext context, BoxConstraints box) {
    final trains = _trains!;
    const pagerSpace = 62.0; // 쪽 넘기기 단추 52 + 간격 10
    final rows =
    ((box.maxHeight - pagerSpace + _gap) / (_rowH + _gap)).floor().clamp(1, 4);
    _perPage = rows;
    _pageCount = (trains.length + rows - 1) ~/ rows;
    // 줄 수가 줄어 쪽 수가 줄었으면 마지막 쪽으로 당긴다.
    if (_page >= _pageCount) _page = _pageCount - 1;
    final showSpecial = trains.any((t) => t.hasSpecial);
    return Column(
      children: [
        for (final t in _shown(trains))
          Padding(
            padding: const EdgeInsets.only(bottom: _gap),
            child: _row(t, showSpecial),
          ),
        const Spacer(),
        TrainPager(
          page: _page,
          pageCount: _pageCount,
          unit: '열차',
          onChanged: (p) => setState(() => _page = p),
        ),
      ],
    );
  }

  /// 열차 한 줄: 번호·시각·걸리는 시간 + [일반실] [특실]
  Widget _row(Train t, bool showSpecial) {
    final primary = Theme.of(context).colorScheme.primary;
    final pickedRow = t.id == _draft.train?.id;
    return Container(
      height: _rowH,
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: pickedRow ? primary : const Color(0xFFC3CAD5),
          width: pickedRow ? 3 : 2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.label,
                    style: const TextStyle(fontSize: 15, color: _mutedColor),
                  ),
                  Text(
                    '${t.departTime} → ${t.arriveTime}'
                        '${t.arrivesNextDay ? ' (다음 날)' : ''}',
                    style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${durationText(t.minutes)} 걸려요',
                    style: const TextStyle(fontSize: 15, color: _mutedColor),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _seatButton(t, SeatClass.normal, pickedRow),
          if (showSpecial) ...[
            const SizedBox(width: 6),
            _seatButton(t, SeatClass.special, pickedRow),
          ],
        ],
      ),
    );
  }

  /// [일반실] / [특실] 단추. 매진이면 회색 "매진", 특실이 없는 열차면 "없음".
  Widget _seatButton(Train t, SeatClass seat, bool pickedRow) {
    final can = _canPick(t, seat);
    final hasSeat = seat == SeatClass.normal || t.hasSpecial;
    return SizedBox(
      width: 72,
      child: TrainChoiceButton(
        label: !hasSeat ? '없음' : (can ? seat.label : '매진'),
        selected: pickedRow && _draft.seatClass == seat,
        height: 56,
        fontSize: 18,
        onPressed: can ? () => _pick(t, seat) : null,
      ),
    );
  }

  /// 그날 탈 수 있는 열차가 없을 때.
  Widget _empty() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '이날은 더 탈 수 있는 열차가 없어요.\n다른 날짜를 골라 주세요.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, height: 1.5),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: _backToDate,
            child: const Text('다른 날짜 고르기'),
          ),
        ],
      ),
    );
  }
}