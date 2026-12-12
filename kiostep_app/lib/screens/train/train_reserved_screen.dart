import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_models.dart';
import '../../data/models.dart';
import '../../data/train_ticket_store.dart';
import '../../widgets/practice_tone.dart';
import 'train_kiosk.dart';
import 'train_ticket_screen.dart';

const Color _mutedColor = ToneColors.mutedInk;
const Color _doneColor = Color(0xFF1E6B45);

/// "10:28" → "10시 28분", "11:00" → "11시"
String _spokenTime(String hhmm) {
  final p = hhmm.split(':');
  final h = int.parse(p[0]);
  final m = int.parse(p[1]);
  return m == 0 ? '$h시' : '$h시 $m분';
}

/// 예약한 승차권 찾기 1: 승차권 사기로 산 표를 타는 날짜별로 보여 주고, 뽑을 표를 고른다.
/// 연습하기에서는 연습에서 산 표만, 미션하기에서는 미션에서 산 표만 보여 준다.
/// 이미 떠난 열차의 표는 보이지 않는다.
class TrainReservedListScreen extends StatefulWidget {
  const TrainReservedListScreen({super.key, this.now});

  /// 지금 시각(테스트에서 정한다). null이면 실제 시각.
  final DateTime? now;

  @override
  State<TrainReservedListScreen> createState() =>
      _TrainReservedListScreenState();
}

class _TrainReservedListScreenState extends State<TrainReservedListScreen> {
  /// 미션하기로 들어왔는지. 미션에서 산 표만 보여 준다.
  final bool _mission = currentMission.value != null;

  /// 아직 떠나지 않은 표(날짜, 시각 순서). 불러오는 중이면 null.
  List<TrainBookingDraft>? _tickets;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await TrainTicketStore.upcoming(
      mission: _mission,
      now: widget.now,
    );
    if (!mounted) return;
    setState(() => _tickets = list);
  }

  /// 표를 고르면 예약 내역 화면으로 간다.
  void _open(TrainBookingDraft t) {
    sayChoice(
      context,
      '',
      sentence: '${spokenDate(t.date!)} ${_spokenTime(t.train!.departTime)} '
          '${t.arrival!.name}행 표를 선택했어요.',
    );
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TrainReservedDetailScreen(draft: t),
    ));
  }

  /// 말로 고르기. "첫 번째", "2번", "부산 가는 표", "내일 표".
  Future<bool> _onVoice(String heard) async {
    final list = _tickets;
    if (list == null || list.isEmpty) return false;
    final text = heard.replaceAll(RegExp(r'\s+'), '');
    int? index;
    final byNumber = RegExp(r'(\d+)번').firstMatch(text);
    if (byNumber != null) {
      index = int.parse(byNumber.group(1)!) - 1;
    } else {
      const order = ['첫', '두', '세', '네', '다섯'];
      for (var i = 0; i < order.length; i++) {
        if (text.contains('${order[i]}번')) index = i;
      }
    }
    if (index == null) {
      final today = _today;
      final tomorrow = today.add(const Duration(days: 1));
      for (var i = 0; i < list.length && index == null; i++) {
        final t = list[i];
        if (text.contains(t.arrival!.name) ||
            (text.contains('오늘') && t.date == today) ||
            (text.contains('내일') && t.date == tomorrow)) {
          index = i;
        }
      }
    }
    if (index == null) return false;
    if (index < 0 || index >= list.length) {
      sayChoice(context, '', sentence: '그 번호의 표는 없어요. 다시 말씀해 주세요.');
      return true;
    }
    _open(list[index]);
    return true;
  }

  DateTime get _today {
    final n = widget.now ?? DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  Widget build(BuildContext context) {
    final list = _tickets;
    final empty = list != null && list.isEmpty;
    return TrainKioskScaffold(
      guide: empty
          ? '아직 예약한 승차권이 없어요. 먼저 승차권 사기로 표를 사 주세요.'
          : _mission
          ? '미션에서 산 승차권이에요. 뽑을 표를 눌러 주세요.'
          : '연습에서 산 승차권이에요. 뽑을 표를 눌러 주세요.',
      summary: list == null || empty
          ? '예약한 승차권 찾기'
          : '예약한 승차권 ${list.length}장',
      onVoice: _onVoice,
      bottom: empty
          ? ElevatedButton(
              style: trainBottomButton(context),
              onPressed: sayAnd(
                context,
                '승차권 사러 가기',
                () => Navigator.of(context).pop(),
              ),
              child: const Text('승차권 사러 가기'),
            )
          : null,
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : empty
          ? _Empty(mission: _mission)
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              children: _rows(list),
            ),
    );
  }

  /// 날짜 제목 아래에 그날 표를 차례로 놓는다.
  List<Widget> _rows(List<TrainBookingDraft> list) {
    final today = _today;
    final tomorrow = today.add(const Duration(days: 1));
    final rows = <Widget>[];
    DateTime? shown;
    for (var i = 0; i < list.length; i++) {
      final t = list[i];
      final date = t.date!;
      if (date != shown) {
        shown = date;
        if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
        rows.add(_DateHeader(
          date: date,
          near: date == today ? '오늘' : (date == tomorrow ? '내일' : null),
        ));
        rows.add(const SizedBox(height: 6));
      }
      rows.add(_TicketCard(
        key: ValueKey('reserved-ticket-$i'),
        ticket: t,
        onTap: () => _open(t),
      ));
      rows.add(const SizedBox(height: 10));
    }
    return rows;
  }
}

/// 산 표가 없을 때의 안내.
class _Empty extends StatelessWidget {
  const _Empty({required this.mission});

  /// 미션하기로 들어왔는지.
  final bool mission;

  @override
  Widget build(BuildContext context) {
    final tone = trainTone(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: tone.fill,
              shape: BoxShape.circle,
              border: Border.all(color: tone.border),
            ),
            child: Icon(
              Icons.confirmation_number_outlined,
              size: 46,
              color: tone.accent,
            ),
          ),
          const SizedBox(height: 16),
          const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '예약한 승차권이 없어요',
              maxLines: 1,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: ToneColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            mission
                ? '미션대로 표를 사면\n여기에 날짜별로 모여요.'
                : '연습하기에서 표를 사면\n여기에 날짜별로 모여요.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              height: 1.5,
              color: ToneColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// 날짜 제목. 예) "12월 13일 (일)" + [내일]
class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.date, this.near});

  final DateTime date;

  /// "오늘" 또는 "내일". 그 밖의 날은 null.
  final String? near;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 글자를 크게 본 좁은 화면에서도 한 줄에 들어가게 줄인다.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              dateText(date),
              maxLines: 1,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: ToneColors.ink,
              ),
            ),
          ),
        ),
        if (near != null) ...[
          const SizedBox(width: 8),
          TonePill(near!, tone: trainTone(context)),
        ],
      ],
    );
  }
}

/// 표 한 장: "서울 → 부산 / 10:28 출발 · KTX 101 / 일반실 · 경로 1명".
class _TicketCard extends StatelessWidget {
  const _TicketCard({super.key, required this.ticket, required this.onTap});

  final TrainBookingDraft ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = trainTone(context);
    final t = ticket.train!;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        backgroundColor: trainCardFill,
        foregroundColor: tone.accent,
        side: BorderSide(color: tone.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ticket.departure!.name} → ${ticket.arrival!.name}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: ToneColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${t.departTime} 출발 · ${t.label}',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: tone.accent,
                  ),
                ),
                Text(
                  '${ticket.seatClass.label} · ${ticket.peopleText}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.normal,
                    color: _mutedColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TrainArrowDot(color: tone.accent, size: 34),
        ],
      ),
    );
  }
}

/// 예약한 승차권 찾기 2: 고른 표의 내역을 보여 주고 승차권을 뽑는다.
/// 살 때 이미 결제한 표라서 결제 단계는 없다.
class TrainReservedDetailScreen extends StatelessWidget {
  const TrainReservedDetailScreen({super.key, required this.draft});

  /// 고른 표.
  final TrainBookingDraft draft;

  /// "승차권 뽑기": 승차권 화면으로 간다(뽑은 뒤에는 이 화면으로 돌아올 수 없다).
  void _print(BuildContext context) {
    sayChoice(context, '승차권 뽑기');
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => TrainTicketScreen(draft: draft, reserved: true),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = draft.train!;
    final d = draft.date!;
    final tone = trainTone(context);
    final primary = tone.accent;
    return TrainKioskScaffold(
      guide: '예약 내역이에요. 내용이 맞는지 보고 승차권 뽑기를 눌러 주세요.',
      summary:
          '${draft.departure!.name} → ${draft.arrival!.name} · ${shortDate(d)}',
      onVoice: (heard) async {
        if (!VoiceMatch.hasAny(heard, ['뽑기', '뽑아', '발권', '출력', '맞아', '받기'])) {
          return false;
        }
        _print(context);
        return true;
      },
      onConfirm: () => _print(context),
      bottom: ElevatedButton(
        style: trainBottomButton(context),
        onPressed: () => _print(context),
        child: const Text('승차권 뽑기'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '예약 내역',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: ToneColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '내가 산 표가 맞는지 확인하세요.',
              style: TextStyle(fontSize: 19, color: ToneColors.ink),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
              decoration: BoxDecoration(
                color: trainCardFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tone.border, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _stop(draft.departure!.name, t.departTime, primary),
                      ),
                      TrainArrowDot(
                        icon: Icons.arrow_forward,
                        color: primary,
                        size: 34,
                      ),
                      Expanded(
                        child: _stop(
                          draft.arrival!.name,
                          '${t.arriveTime}${t.arrivesNextDay ? ' (+1)' : ''}',
                          primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(height: 1, color: tone.border),
                  const SizedBox(height: 8),
                  _infoRow('날짜', dateText(d)),
                  _infoRow('열차', '${t.label} · ${draft.seatClass.label}'),
                  _infoRow('자리', seatText(draft)),
                  _infoRow('인원', draft.peopleText),
                  _infoRow('요금', '${won(draft.totalPrice)} · 결제 완료', done: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: ToneColors.credit.fill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ToneColors.credit.border),
              ),
              child: const Text(
                '살 때 이미 결제한 표예요. 돈을 다시 내지 않고 승차권만 뽑으면 돼요.',
                style: TextStyle(fontSize: 18, height: 1.5, color: ToneColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 역 이름과 시각.
  Widget _stop(String name, String time, Color primary) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: ToneColors.ink,
            ),
          ),
        ),
        Text(
          time,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primary),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value, {bool done = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(label, style: const TextStyle(fontSize: 18, color: _mutedColor)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: done ? _doneColor : ToneColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
