import 'package:material_ui/material_ui.dart';

import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_tracker.dart';
import '../../data/models.dart';
import '../../widgets/practice_tone.dart';
import 'train_kiosk.dart';
import 'train_list_screen.dart';

/// 인원 종류 한 줄.
enum _Group {
  senior('경로', '만 65세 이상'),
  adult('어른·청소년', '만 13세 이상'),
  child('어린이', '만 6~12세');

  const _Group(this.label, this.age);
  final String label;
  final String age;

  /// 읽어 줄 때 쓰는 이름("어른·청소년"은 "어른"으로).
  String get spoken => this == _Group.adult ? '어른' : label;
}

/// 기차 키오스크 4단계: 인원 고르기(종류마다 0~5명).
class TrainPeopleScreen extends StatefulWidget {
  const TrainPeopleScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<TrainPeopleScreen> createState() => _TrainPeopleScreenState();
}

class _TrainPeopleScreenState extends State<TrainPeopleScreen> {
  TrainBookingDraft get _draft => widget.draft;

  /// 직접 고른 종류들. 처음 정해진 수(어른 1명)를 바꾸는 것은 실수가 아니다.
  final Set<_Group> _picked = {};

  int _count(_Group g) => switch (g) {
    _Group.senior => _draft.seniors,
    _Group.adult => _draft.adults,
    _Group.child => _draft.children,
  };

  void _setCount(_Group g, int v) {
    switch (g) {
      case _Group.senior:
        _draft.seniors = v;
      case _Group.adult:
        _draft.adults = v;
      case _Group.child:
        _draft.children = v;
    }
  }

  /// 숫자 단추. "경로 2명을 선택했어요. 모두 3명이에요."
  void _pick(_Group g, int v) {
    // 직접 고른 사람 수를 다른 수로 바꾸면 실수로 센다.
    if (_picked.contains(g) && _count(g) != v) missionTracker.mistake();
    _picked.add(g);
    setState(() => _setCount(g, v));
    final label = v == 0 ? '${g.spoken} 없음' : '${g.spoken} $v명';
    sayChoice(context, label,
        sentence: '${chosenSentence(label)}. 모두 ${_draft.totalPeople}명이에요.');
  }

  /// 다음 화면. 8단계에서 새 열차 목록으로 바꾼다(지금은 예전 화면).
  void _goNext() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TrainListScreen(draft: _draft),
    ));
  }

  /// "경로 한 명", "어른 두 명 어린이 한 명". 말하지 않은 종류는 0명.
  Future<bool> _onVoice(String heard) async {
    final p = VoiceMatch.people(heard);
    if (p.adults == null && p.children == null && p.seniors == null) {
      return false;
    }
    final next = {
      _Group.senior: (p.seniors ?? 0).clamp(0, 5),
      _Group.adult: (p.adults ?? 0).clamp(0, 5),
      _Group.child: (p.children ?? 0).clamp(0, 5),
    };
    // 직접 고른 사람 수가 말로 바뀌면 실수로 센다.
    if (next.entries.any((e) => _picked.contains(e.key) && _count(e.key) != e.value)) {
      missionTracker.mistake();
    }
    _picked.addAll(_Group.values);
    setState(() {
      for (final e in next.entries) {
        _setCount(e.key, e.value);
      }
    });
    if (_draft.totalPeople == 0) {
      sayChoice(context, '', sentence: '몇 분인지 다시 말씀해 주세요.');
      return true;
    }
    final said = _draft.peopleText.replaceAll(' · ', ', ');
    sayChoice(context, said,
        sentence: '${chosenSentence(said)}. 모두 ${_draft.totalPeople}명이에요.');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final total = _draft.totalPeople;
    return TrainKioskScaffold(
      guide: '몇 분이 가시나요? 종류마다 사람 수를 눌러 주세요.',
      step: 4,
      summary: trainSummary(_draft, 4),
      layout: _draft.layout,
      onVoice: _onVoice,
      onConfirm: total == 0 ? null : _goNext,
      bottom: TrainConfirmButton(
        label: '모두 $total명 · 확인',
        waitingLabel: '몇 분인지 골라 주세요',
        onPressed: total == 0 ? null : _goNext,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final g in _Group.values) ...[
              _groupRow(g),
              const SizedBox(height: 14),
            ],
            const Text(
              '경로는 요금이 할인돼요. 열차 안에서 신분증을 보여 달라고 할 수 있어요.',
              style: TextStyle(fontSize: 17, height: 1.5, color: ToneColors.mutedInk),
            ),
          ],
        ),
      ),
    );
  }

  /// "경로 만 65세 이상" 제목 + [0][1][2][3][4][5]
  Widget _groupRow(_Group g) {
    final count = _count(g);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              g.label,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: ToneColors.ink,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              g.age,
              style: const TextStyle(fontSize: 16, color: ToneColors.mutedInk),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var v = 0; v <= 5; v++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: TrainChoiceButton(
                    label: '$v',
                    selected: count == v,
                    height: 50,
                    fontSize: 22,
                    onPressed: () => _pick(g, v),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}