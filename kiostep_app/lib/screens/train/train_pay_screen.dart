import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mission_tracker.dart';
import '../../data/models.dart';
import '../../data/train_ticket_store.dart';
import '../../widgets/pay_icon.dart';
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
  // 산 표는 "예약한 승차권 찾기"에서 다시 뽑아 볼 수 있게 모아 둔다.
  // 연습에서 산 표와 미션에서 산 표를 따로 모으고, 미션 중에는 미션대로 산 표만 모은다.
  if (grade == null || grade.success) {
    TrainTicketStore.add(draft, mission: mission != null);
  }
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
Widget _note(BuildContext context, String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: PracticePalette.of(context).credit.fill,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: PracticePalette.of(context).credit.border),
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

/// 기차 키오스크 6단계: 고른 내용을 확인하고 결제 방법(카드 / 휴대폰 / 쿠폰)을 고른다.
class TrainPayScreen extends StatelessWidget {
  const TrainPayScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  void _choose(BuildContext context, PayMethod method) {
    sayChoice(context, method.label);
    draft.payMethod = method;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TrainPayDeviceScreen(draft: draft, method: method),
    ));
  }

  /// "카드로 할게요", "휴대폰 결제", "쿠폰 쓸게요"
  Future<bool> _onVoice(BuildContext context, String heard) async {
    final method = PayMethod.fromVoice(heard);
    if (method == null) return false;
    _choose(context, method);
    return true;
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
      guide: '고른 내용이 맞는지 보고, 결제 수단을 눌러 주세요.',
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
            const Text(
              '결제 수단을 선택해 주세요',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: _inkColor,
              ),
            ),
            const SizedBox(height: 10),
            for (final m in PayMethod.values) ...[
              _methodTile(context, m),
              const SizedBox(height: 10),
            ],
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

  /// 결제 수단 한 줄: 동그란 그림, 이름과 설명, 화살표.
  Widget _methodTile(BuildContext context, PayMethod method) {
    final tone = trainTone(context);
    final primary = tone.accent;
    return Material(
      color: trainCardFill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tone.border, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _choose(context, method),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tone.fill,
                  border: Border.all(color: tone.border, width: 1.3),
                ),
                child: Icon(payIcon(method), size: 32, color: primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.label,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _inkColor,
                      ),
                    ),
                    Text(
                      method.subtitle,
                      style: const TextStyle(fontSize: 18, color: _mutedColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TrainArrowDot(
                color: primary,
                icon: Icons.arrow_forward_rounded,
                size: 36,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── 결제기 앞 동작 ─────────────────────────

/// 결제 방법마다 다른 말: 무엇을 어디에 어떻게 하는지.
class _PayAct {
  const _PayAct({
    required this.title,
    required this.guide,
    required this.slot,
    required this.help,
    required this.button,
    required this.tapLabel,
    required this.said,
    required this.grab,
    required this.paidGuide,
    required this.paidNote,
    required this.takeButton,
    required this.takeLabel,
    required this.takeSaid,
    required this.voice,
  });

  /// 화면 가운데 큰 글. 예) "카드를 꽂아 주세요"
  final String title;

  /// 화면 위 안내.
  final String guide;

  /// 끌어다 놓는 곳의 이름. 예) "카드 넣는 곳"
  final String slot;

  /// 아래 설명 상자.
  final String help;

  /// 아래 단추와, 그것을 눌렀을 때 읽어 주는 이름.
  final String button;
  final String tapLabel;

  /// 꽂았을(댔을, 비췄을) 때 읽어 주는 말.
  final String said;

  /// 끌기 시작했을 때 읽어 주는 말.
  final String grab;

  /// 결제가 끝난 뒤의 화면 위 안내와 꿀색 상자.
  final String paidGuide;
  final String paidNote;

  /// 결제가 끝난 뒤의 아래 단추와, 눌렀을 때 읽어 주는 이름·말.
  final String takeButton;
  final String takeLabel;
  final String takeSaid;

  /// 말로 할 때 알아듣는 낱말.
  final List<String> voice;

  static const _dragHelp = '끌기 어려우면 아래 단추를 눌러도 돼요.';

  static _PayAct of(PayMethod method) => switch (method) {
    PayMethod.card => const _PayAct(
      title: '카드를 꽂아 주세요',
      guide: '카드를 끌어서 아래 카드 넣는 곳에 꽂아 주세요.',
      slot: '카드 넣는 곳',
      help: '카드를 손가락으로 끌어서 "카드 넣는 곳"에 놓아 주세요.\n$_dragHelp',
      button: '카드 꽂기 (연습)',
      tapLabel: '카드 꽂기',
      said: '카드를 꽂았어요. 결제가 끝났어요. 이제 카드를 빼 주세요.',
      grab: '카드를 잡았어요. 아래 카드 넣는 곳까지 끌어 주세요.',
      paidGuide: '결제가 끝났어요. 카드를 빼 주세요.',
      paidNote: '이제 카드를 빼 주세요.\n승차권은 곧 나와요.',
      takeButton: '카드 뺐어요 · 승차권 받기',
      takeLabel: '카드 뺐어요',
      takeSaid: '카드를 뺐어요. 승차권이 나와요.',
      voice: ['꽂', '넣', '카드'],
    ),
    PayMethod.phone => const _PayAct(
      title: '휴대폰을 대 주세요',
      guide: '휴대폰에서 결제 앱을 켜고, 아래 휴대폰 대는 곳에 대 주세요.',
      slot: '휴대폰 대는 곳',
      help: '휴대폰을 손가락으로 끌어서 "휴대폰 대는 곳"에 놓아 주세요.\n$_dragHelp',
      button: '휴대폰 대기 (연습)',
      tapLabel: '휴대폰 대기',
      said: '휴대폰을 댔어요. 결제가 끝났어요. 승차권을 받아 주세요.',
      grab: '휴대폰을 잡았어요. 아래 휴대폰 대는 곳까지 끌어 주세요.',
      paidGuide: '결제가 끝났어요. 승차권을 받아 주세요.',
      paidNote: '휴대폰은 다시 넣어 두세요.\n승차권은 곧 나와요.',
      takeButton: '승차권 받기',
      takeLabel: '승차권 받기',
      takeSaid: '승차권이 나와요.',
      voice: ['대', '휴대폰', '핸드폰', '페이'],
    ),
    PayMethod.coupon => const _PayAct(
      title: '쿠폰 바코드를 비춰 주세요',
      guide: '휴대폰에 쿠폰 바코드를 띄우고, 아래 바코드 읽는 곳에 비춰 주세요.',
      slot: '바코드 읽는 곳',
      help: '바코드가 뜬 휴대폰을 손가락으로 끌어서 "바코드 읽는 곳"에 놓아 주세요.\n$_dragHelp',
      button: '쿠폰 비추기 (연습)',
      tapLabel: '쿠폰 비추기',
      said: '쿠폰을 읽었어요. 결제가 끝났어요. 승차권을 받아 주세요.',
      grab: '휴대폰을 잡았어요. 아래 바코드 읽는 곳까지 끌어 주세요.',
      paidGuide: '결제가 끝났어요. 승차권을 받아 주세요.',
      paidNote: '휴대폰은 다시 넣어 두세요.\n승차권은 곧 나와요.',
      takeButton: '승차권 받기',
      takeLabel: '승차권 받기',
      takeSaid: '승차권이 나와요.',
      voice: ['비추', '비춰', '쿠폰', '바코드', '대'],
    ),
  };
}

/// 결제기 앞에서 하기(연습): 카드는 꽂고, 휴대폰은 대고, 쿠폰은 바코드를 비추면 결제가 끝난다.
/// 카드만 결제 뒤에 다시 빼야 한다.
class TrainPayDeviceScreen extends StatefulWidget {
  const TrainPayDeviceScreen({
    super.key,
    required this.draft,
    required this.method,
  });

  final TrainBookingDraft draft;
  final PayMethod method;

  @override
  State<TrainPayDeviceScreen> createState() => _TrainPayDeviceScreenState();
}

class _TrainPayDeviceScreenState extends State<TrainPayDeviceScreen> {
  bool _paid = false;

  _PayAct get _act => _PayAct.of(widget.method);

  void _insert() {
    sayChoice(context, _act.tapLabel, sentence: _act.said);
    setState(() => _paid = true);
  }

  void _takeOut() {
    sayChoice(context, _act.takeLabel, sentence: _act.takeSaid);
    _openTicket(context, widget.draft);
  }

  Future<bool> _onVoice(String heard) async {
    if (!_paid && VoiceMatch.hasAny(heard, _act.voice)) {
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
      guide: _paid ? _act.paidGuide : _act.guide,
      step: 6,
      summary: '낼 돈 ${won(d.totalPrice)} · ${widget.method.short}',
      layout: d.layout,
      canGoBack: !_paid,
      onVoice: _onVoice,
      onConfirm: _paid ? _takeOut : _insert,
      bottom: ElevatedButton(
        style: trainBottomButton(context),
        onPressed: _paid ? _takeOut : _insert,
        child: Text(_paid ? _act.takeButton : _act.button),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: _paid ? _paidView(d) : _waitingView(),
      ),
    );
  }

  /// 카드(휴대폰)를 끌어서 아래 칸에 놓으면 결제된다. 끌기 어려우면 아래 단추로도 된다.
  Widget _waitingView() {
    final tone = trainTone(context);
    final primary = tone.accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _act.title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: _inkColor,
          ),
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
                data: 'pay',
                onDragStarted: () => sayChoice(context, '', sentence: _act.grab),
                onDraggableCanceled: (_, _) => sayChoice(context, '',
                    sentence: '${_act.slot} 위에 놓아 주세요.'),
                feedback: _face(primary),
                childWhenDragging: _face(primary, ghost: true),
                child: _face(primary),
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
          child: Text(
            _act.help,
            style: const TextStyle(fontSize: 19, height: 1.55, color: _inkColor),
          ),
        ),
      ],
    );
  }

  /// 끌어다 놓을 것의 그림. 카드면 카드, 그 밖에는 휴대폰.
  /// [ghost]면 끌고 가는 동안 원래 자리에 남는 흐린 모양.
  Widget _face(Color primary, {bool ghost = false}) =>
      widget.method == PayMethod.card
      ? _cardFace(primary, ghost: ghost)
      : _phoneFace(primary, ghost: ghost);

  /// 연습용 카드 그림(노란 칩).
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

  /// 연습용 휴대폰 그림(세로로 든 모양). 화면에 결제 표시(휴대폰 결제)나 바코드(쿠폰)가 떠 있다.
  Widget _phoneFace(Color primary, {bool ghost = false}) {
    final coupon = widget.method == PayMethod.coupon;
    return Container(
      width: 84,
      height: 124,
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
      decoration: BoxDecoration(
        color: ghost ? primary.withValues(alpha: .18) : _inkColor,
        borderRadius: BorderRadius.circular(14),
        border: ghost
            ? Border.all(color: primary.withValues(alpha: .35), width: 1.5)
            : null,
      ),
      child: ghost
          ? null
          : Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    coupon ? Icons.qr_code_2 : Icons.contactless,
                    size: 44,
                    color: coupon ? _inkColor : primary,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    coupon ? '쿠폰' : '결제',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: coupon ? _inkColor : primary,
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// 끌어다 놓는 곳. 위로 가져오면 초록으로 바뀐다.
  /// 카드는 넣는 틈, 휴대폰은 대는 표시, 쿠폰은 스캐너의 빨간 불빛을 그린다.
  Widget _slot({required bool hover}) {
    const ink = ToneColors.ink;
    const scanRed = Color(0xFFD32F2F);
    final mark = switch (widget.method) {
      PayMethod.card => Container(
        width: 150,
        height: 12,
        decoration: BoxDecoration(
          color: ink,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      PayMethod.phone => Icon(
        Icons.contactless,
        size: 26,
        color: hover ? _doneColor : ink,
      ),
      PayMethod.coupon => Container(
        width: 150,
        height: 6,
        decoration: BoxDecoration(
          color: scanRed,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    };
    return Container(
      width: 220,
      height: 70,
      decoration: BoxDecoration(
        color: hover
            ? PracticePalette.of(context).practice.fill
            : trainCardFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: hover ? _doneColor : ink, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          mark,
          SizedBox(height: widget.method == PayMethod.phone ? 2 : 6),
          Text(
            hover ? '여기에 놓으세요' : _act.slot,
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
              border: Border.all(
                color: PracticePalette.of(context).practice.border,
                width: 6,
              ),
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
        _note(context, _act.paidNote),
      ],
    );
  }
}
