import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mission_tracker.dart';
import '../../data/models.dart';
import '../../widgets/practice_tone.dart';
import 'train_kiosk.dart';
import 'train_ticket_screen.dart';

const Color _inkColor = ToneColors.ink;
const Color _mutedColor = ToneColors.mutedInk;

/// 얇은 테두리의 밝은 종이 카드 모양.
BoxDecoration _paperCard(BuildContext context, {double radius = 16}) =>
    BoxDecoration(
      color: trainCardFill,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: trainTone(context).border, width: 1.2),
    );
const Color _doneColor = Color(0xFF1E6B45);

/// 결제가 끝나면 승차권 화면으로.
/// 미션 중이면 여기서 채점하고 결과를 서버에 남긴다(F-MS01).
void _openTicket(BuildContext context, TrainBookingDraft draft) {
  final mission = currentMission.value;
  final grade = mission == null
      ? null
      : gradeTrainMission(mission, draft, missionElapsedSec);
  // 저장을 기다리지 않는다. 서버에 못 붙어도 승차권은 바로 나온다.
  // 크레딧이 걸린 오늘의 미션이면, 서버가 산 표를 다시 확인해 크레딧을 준다(F-CR02).
  // 그 답은 승차권 화면이 받아서 보여 준다.
  final credit = mission != null && grade != null
      ? MissionRepository().saveResult(
          mission: mission,
          grade: grade,
          trainTicket: draft,
          steps: missionTracker.finish(wrongSteps: grade.wrongSteps),
        )
      : null;
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => TrainTicketScreen(
      draft: draft,
      grade: grade,
      credit: credit,
      creditAmount: mission?.credit ?? 0,
    ),
  ));
}


/// 꿀색 안내 상자.
Widget _note(String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: ToneColors.credit.fill,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: ToneColors.credit.border),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 20,
        height: 1.5,
        fontWeight: FontWeight.bold,
        color: ToneColors.ink,
      ),
    ),
  );
}

// ───────────────────────── 결제 확인 ─────────────────────────

/// 기차 키오스크 6단계: 고른 내용을 확인하고 결제 방법(카드 / 현금)을 고른다.
class TrainPayScreen extends StatelessWidget {
  const TrainPayScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  void _choose(BuildContext context, PayMethod method) {
    sayChoice(context, method.label);
    draft.payMethod = method;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => method == PayMethod.card
          ? TrainCardScreen(draft: draft)
          : TrainCashScreen(draft: draft),
    ));
  }

  Future<bool> _onVoice(BuildContext context, String heard) async {
    if (VoiceMatch.hasAny(heard, ['카드', '신용', '체크'])) {
      _choose(context, PayMethod.card);
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['현금', '지폐', '돈'])) {
      _choose(context, PayMethod.cash);
      return true;
    }
    return false;
  }

  /// "(경로 할인)" 같은 붙임말. 할인이 없으면 빈 글자.
  String get _discountText {
    final kinds = [
      if (draft.seniors > 0) '경로',
      if (draft.children > 0) '어린이',
    ];
    return kinds.isEmpty ? '' : ' (${kinds.join('·')} 할인)';
  }

  @override
  Widget build(BuildContext context) {
    final t = draft.train!;
    final tone = trainTone(context);
    final primary = tone.accent;
    return TrainKioskScaffold(
      guide: '고른 내용이 맞는지 보고, 카드나 현금을 눌러 주세요.',
      step: 6,
      summary: '고른 내용을 한 번 더 확인하세요',
      layout: draft.layout,
      onVoice: (heard) => _onVoice(context, heard),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: _paperCard(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${draft.departure!.name} → ${draft.arrival!.name}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: _inkColor,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: tone.fill,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: tone.border),
                        ),
                        child: Text(
                          '${t.label} · ${draft.seatClass.label}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _infoRow('날짜', dateText(draft.date!)),
                  _infoRow('시간', '${t.departTime} 출발 → ${t.arriveTime} 도착'),
                  _infoRow('인원', draft.peopleText),
                  _infoRow('자리', seatText(draft)),
                  Divider(height: 18, color: tone.border),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      // "(경로·어린이 할인)"이 붙어 길어져도 금액을 밀어내지 않게 한다.
                      Flexible(
                        child: Text(
                          '낼 돈$_discountText',
                          style: const TextStyle(fontSize: 18, color: _mutedColor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        won(draft.totalPrice),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _methodButton(context, PayMethod.card, Icons.credit_card,
                      filled: true),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _methodButton(context, PayMethod.cash, Icons.payments_outlined,
                      filled: false),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(label, style: const TextStyle(fontSize: 19, color: _mutedColor)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: _inkColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// [카드] / [현금] 큰 단추. 아이콘은 동그라미 안에 둔다.
  Widget _methodButton(BuildContext context, PayMethod method, IconData icon,
      {required bool filled}) {
    final tone = trainTone(context);
    final primary = tone.accent;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 100),
        backgroundColor: filled ? primary : tone.fill,
        foregroundColor: filled ? Colors.white : primary,
        side: BorderSide(color: filled ? primary : tone.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      onPressed: () => _choose(context, method),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? Colors.white.withValues(alpha: .16) : Colors.white,
              border: Border.all(
                color: filled ? Colors.white.withValues(alpha: .35) : tone.border,
              ),
            ),
            child: Icon(icon, size: 34),
          ),
          const SizedBox(height: 6),
          Text(
            method.label,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── 카드 ─────────────────────────

/// 카드로 내기(연습): 카드를 꽂으면 바로 결제가 끝난다.
class TrainCardScreen extends StatefulWidget {
  const TrainCardScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<TrainCardScreen> createState() => _TrainCardScreenState();
}

class _TrainCardScreenState extends State<TrainCardScreen> {
  bool _paid = false;

  void _insert() {
    sayChoice(context, '카드 꽂기',
        sentence: '카드를 꽂았어요. 결제가 끝났어요. 이제 카드를 빼 주세요.');
    setState(() => _paid = true);
  }

  void _takeOut() {
    sayChoice(context, '카드 뺐어요', sentence: '카드를 뺐어요. 승차권이 나와요.');
    _openTicket(context, widget.draft);
  }

  Future<bool> _onVoice(String heard) async {
    if (!_paid && VoiceMatch.hasAny(heard, ['꽂', '넣', '카드'])) {
      _insert();
      return true;
    }
    if (_paid && VoiceMatch.hasAny(heard, ['뺐', '빼', '받', '승차권'])) {
      _takeOut();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return TrainKioskScaffold(
      guide: _paid
          ? '결제가 끝났어요. 카드를 빼 주세요.'
          : '카드를 끌어서 아래 카드 넣는 곳에 꽂아 주세요.',
      step: 6,
      summary: '낼 돈 ${won(d.totalPrice)} · 카드',
      layout: d.layout,
      canGoBack: !_paid,
      onVoice: _onVoice,
      onConfirm: _paid ? _takeOut : _insert,
      bottom: ElevatedButton(
        style: trainBottomButton(context),
        onPressed: _paid ? _takeOut : _insert,
        child: Text(_paid ? '카드 뺐어요 · 승차권 받기' : '카드 꽂기 (연습)'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: _paid ? _paidView(d) : _waitingView(),
      ),
    );
  }

  /// 카드를 끌어서 "카드 넣는 곳"에 놓으면 결제된다. 끌기 어려우면 아래 단추로도 된다.
  Widget _waitingView() {
    final tone = trainTone(context);
    final primary = tone.accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '카드를 꽂아 주세요',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _inkColor),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tone.fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tone.border, width: 1.2),
          ),
          child: Column(
            children: [
              Draggable<String>(
                data: 'card',
                onDragStarted: () => sayChoice(context, '',
                    sentence: '카드를 잡았어요. 아래 카드 넣는 곳까지 끌어 주세요.'),
                onDraggableCanceled: (_, _) => sayChoice(context, '',
                    sentence: '카드 넣는 곳 위에 놓아 주세요.'),
                feedback: _cardFace(primary),
                childWhenDragging: _cardFace(primary, ghost: true),
                child: _cardFace(primary),
              ),
              const SizedBox(height: 6),
              TrainArrowDot(icon: Icons.arrow_downward, color: primary, size: 36),
              const SizedBox(height: 6),
              DragTarget<String>(
                onAcceptWithDetails: (_) => _insert(),
                builder: (context, candidates, rejected) =>
                    _slot(hover: candidates.isNotEmpty),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: _paperCard(context, radius: 14),
          child: const Text(
            '카드를 손가락으로 끌어서 "카드 넣는 곳"에 놓아 주세요.\n끌기 어려우면 아래 단추를 눌러도 돼요.',
            style: TextStyle(fontSize: 19, height: 1.55, color: _inkColor),
          ),
        ),
      ],
    );
  }

  /// 연습용 카드 그림(노란 칩). [ghost]면 끌고 가는 동안 원래 자리에 남는 흐린 모양.
  Widget _cardFace(Color primary, {bool ghost = false}) {
    return Container(
      width: 132,
      height: 84,
      padding: const EdgeInsets.all(12),
      alignment: Alignment.topLeft,
      decoration: BoxDecoration(
        color: ghost ? primary.withValues(alpha: .18) : primary,
        borderRadius: BorderRadius.circular(12),
        border: ghost
            ? Border.all(color: primary.withValues(alpha: .35), width: 1.5)
            : null,
      ),
      child: ghost
          ? null
          : Container(
        width: 26,
        height: 20,
        decoration: BoxDecoration(
          color: const Color(0xFFF2A900),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  /// 카드 넣는 곳. 카드를 위로 가져오면 초록으로 바뀐다.
  Widget _slot({required bool hover}) {
    const ink = ToneColors.ink;
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: hover ? ToneColors.practice.fill : trainCardFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: hover ? _doneColor : ink, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 150,
            height: 12,
            decoration: BoxDecoration(
              color: ink,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hover ? '여기에 놓으세요' : '카드 넣는 곳',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: hover ? _doneColor : ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paidView(TrainBookingDraft d) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: _doneColor,
              shape: BoxShape.circle,
              border: Border.all(color: ToneColors.practice.border, width: 6),
            ),
            child: const Icon(Icons.check, size: 56, color: Colors.white),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '결제가 끝났어요',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: _doneColor),
        ),
        Text(
          won(d.totalPrice),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _inkColor),
        ),
        const SizedBox(height: 16),
        _note('이제 카드를 빼 주세요.\n승차권은 곧 나와요.'),
      ],
    );
  }
}

// ───────────────────────── 현금 ─────────────────────────

/// 지폐 한 종류.
class _Bill {
  const _Bill(this.value, this.label, this.spoken, this.bg, this.line);

  final int value;
  final String label;

  /// 읽어 줄 때 쓰는 이름. 예) "만 원"
  final String spoken;
  final Color bg;
  final Color line;
}

const List<_Bill> _bills = [
  _Bill(50000, '5만원', '오만 원', Color(0xFFFFF1C2), Color(0xFFB8921C)),
  _Bill(10000, '1만원', '만 원', Color(0xFFDFF0E2), Color(0xFF4E8A5B)),
  _Bill(5000, '5천원', '오천 원', Color(0xFFE7E7E7), Color(0xFFB85A32)),
  _Bill(1000, '1천원', '천 원', Color(0xFFDCE8F7), Color(0xFF4F7BB8)),
];

/// 현금으로 내기(연습): 지폐 단추로 돈을 넣고, 모자라지 않으면 승차권을 받는다.
class TrainCashScreen extends StatefulWidget {
  const TrainCashScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<TrainCashScreen> createState() => _TrainCashScreenState();
}

class _TrainCashScreenState extends State<TrainCashScreen> {
  int _inserted = 0;

  int get _price => widget.draft.totalPrice;

  /// 남은 돈. 0보다 작으면 거스름돈.
  int get _rest => _price - _inserted;

  void _insert(_Bill b) {
    setState(() => _inserted += b.value);
    final rest = _rest;
    final after = rest > 0
        ? '${won(rest)} 더 넣어 주세요.'
        : (rest == 0 ? '다 넣었어요.' : '거스름돈은 ${won(-rest)}이에요.');
    sayChoice(context, b.spoken, sentence: '${b.spoken}을 넣었어요. $after');
  }

  void _giveBack() {
    final back = _inserted;
    // 넣은 돈을 돌려받으면 잘못 넣은 것이라 실수로 센다.
    if (back > 0) missionTracker.mistake();
    sayChoice(context, '넣은 돈 돌려받기',
        sentence: back == 0 ? '아직 넣은 돈이 없어요.' : '넣은 돈 ${won(back)}을 돌려드렸어요.');
    setState(() => _inserted = 0);
  }

  void _done() {
    final change = -_rest;
    sayChoice(context, '승차권 받기',
        sentence: change > 0 ? '승차권과 거스름돈 ${won(change)}이 나와요.' : '승차권이 나와요.');
    _openTicket(context, widget.draft);
  }

  /// "오만 원", "만 원", "오천 원", "천 원"
  _Bill? _billFromVoice(String heard) {
    if (VoiceMatch.hasAny(heard, ['오만', '5만', '50000'])) return _bills[0];
    if (VoiceMatch.hasAny(heard, ['오천', '5천', '5000'])) return _bills[2];
    if (VoiceMatch.hasAny(heard, ['만원', '1만', '일만', '10000'])) return _bills[1];
    if (VoiceMatch.hasAny(heard, ['천원', '1천', '일천', '1000'])) return _bills[3];
    return null;
  }

  Future<bool> _onVoice(String heard) async {
    if (VoiceMatch.hasAny(heard, ['돌려', '반환', '취소'])) {
      _giveBack();
      return true;
    }
    if (_rest <= 0 && VoiceMatch.hasAny(heard, ['승차권', '받기', '받을'])) {
      _done();
      return true;
    }
    final b = _billFromVoice(heard);
    if (b == null) return false;
    _insert(b);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final rest = _rest;
    final enough = rest <= 0;
    final restColor = enough ? _doneColor : const Color(0xFFA65800);
    return TrainKioskScaffold(
      guide: '지폐를 넣어 주세요. 연습이라 지폐 단추를 누르면 돼요.',
      step: 6,
      summary: '낼 돈 ${won(_price)} · 현금',
      layout: widget.draft.layout,
      onVoice: _onVoice,
      onConfirm: enough ? _done : null,
      bottom: TrainConfirmButton(
        label: rest < 0 ? '승차권 받기 · 거스름돈 ${won(-rest)}' : '승차권 받기',
        waitingLabel: '${won(rest)} 더 넣어 주세요',
        onPressed: enough ? _done : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              decoration: _paperCard(context),
              child: Column(
                children: [
                  _moneyRow('낼 돈', won(_price), _inkColor),
                  _moneyRow('넣은 돈', won(_inserted), primary),
                  Divider(height: 12, color: trainTone(context).border),
                  _moneyRow(enough ? '거스름돈' : '남은 돈', won(rest.abs()), restColor,
                      big: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _billButton(_bills[0])),
                const SizedBox(width: 10),
                Expanded(child: _billButton(_bills[1])),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _billButton(_bills[2])),
                const SizedBox(width: 10),
                Expanded(child: _billButton(_bills[3])),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                backgroundColor: trainTone(context).fill,
                side: BorderSide(color: trainTone(context).border, width: 1.5),
                textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              onPressed: _giveBack,
              child: const Text('넣은 돈 돌려받기'),
            ),
            const SizedBox(height: 10),
            const Text(
              '거스름돈은 승차권과 함께 나와요.',
              style: TextStyle(fontSize: 17, color: ToneColors.mutedInk),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moneyRow(String label, String value, Color color, {bool big = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 19,
              color: big ? color : _mutedColor,
              fontWeight: big ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: big ? 28 : 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  /// 지폐 단추. 지폐 색 바탕에 "1만원 / 넣기".
  Widget _billButton(_Bill b) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 64),
        backgroundColor: b.bg,
        foregroundColor: _inkColor,
        side: BorderSide(color: b.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: () => _insert(b),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            b.label,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const Text(
            '넣기',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
          ),
        ],
      ),
    );
  }
}