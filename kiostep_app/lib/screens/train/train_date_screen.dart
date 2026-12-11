import 'package:material_ui/material_ui.dart';

import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_tracker.dart';
import '../../data/models.dart';
import '../../widgets/practice_tone.dart';
import 'train_kind_screen.dart';
import 'train_kiosk.dart';

const Color _sundayColor = Color(0xFFB3261E);
const Color _inkColor = ToneColors.ink;
const Color _offColor = trainOffInk;
const double _rowGap = 4;
const double _bodyPadding = 12;

/// 날짜 한 칸의 높이. 손가락으로 누르기 쉬운 크기보다 작아지지 않게 한다.
const double _minCell = 44;
const double _maxCell = 52;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 기차 키오스크 2단계: 날짜 고르기.
/// 오늘·내일 단추와 달력(오늘부터 한 달 뒤까지 고를 수 있다).
class TrainDateScreen extends StatefulWidget {
  const TrainDateScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<TrainDateScreen> createState() => _TrainDateScreenState();
}

class _TrainDateScreenState extends State<TrainDateScreen> {
  late final DateTime _today;
  late final DateTime _last;

  /// 고를 수 있는 날(오늘 ~ 한 달 뒤). [1]은 내일.
  late final List<DateTime> _days;

  /// 달력에 보이는 달(그달 1일).
  late DateTime _month;

  TrainBookingDraft get _draft => widget.draft;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _last = DateTime(_today.year, _today.month + 1, _today.day);
    _days = [
      for (var d = _today;
      !d.isAfter(_last);
      d = DateTime(d.year, d.month, d.day + 1))
        d,
    ];
    _draft.date ??= _today;
    _month = DateTime(_draft.date!.year, _draft.date!.month);
  }

  /// 날짜를 직접 골랐는지. 처음 정해진 날짜(오늘)를 바꾸는 것은 실수가 아니다.
  bool _picked = false;

  bool get _canPrev => _month.isAfter(DateTime(_today.year, _today.month));
  bool get _canNext => _month.isBefore(DateTime(_last.year, _last.month));

  /// 날짜를 고른다. 오늘·내일이면 그 말도 붙여 읽는다.
  void _pick(DateTime d) {
    final when = _sameDay(d, _today)
        ? '오늘, '
        : (_sameDay(d, _days[1]) ? '내일, ' : '');
    sayChoice(context, '$when${spokenDate(d)}');
    // 직접 고른 날짜를 다른 날로 바꾸면 실수로 센다.
    final before = _draft.date;
    if (_picked && before != null && !_sameDay(before, d)) {
      missionTracker.mistake();
    }
    _picked = true;
    setState(() {
      _draft.date = d;
      _month = DateTime(d.year, d.month);
    });
  }

  void _moveMonth(int delta) {
    final m = DateTime(_month.year, _month.month + delta);
    sayChoice(context, '',
        sentence: '${delta > 0 ? '다음 달' : '지난달'}로 넘겼어요. ${m.month}월이에요.');
    setState(() => _month = m);
  }

  /// 다음 화면: 열차 종류 고르기.
  void _goNext() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TrainKindScreen(draft: _draft),
    ));
  }

  /// "12월 3일"처럼 달까지 말하면 그 날, 아니면 "내일", "3일", "금요일".
  DateTime? _dateFromVoice(String heard) {
    final text = heard.replaceAll(RegExp(r'\s+'), '');
    final md = RegExp(r'(\d{1,2})월(\d{1,2})일').firstMatch(text);
    if (md != null) {
      final month = int.parse(md.group(1)!);
      final day = int.parse(md.group(2)!);
      for (final d in _days) {
        if (d.month == month && d.day == day) return d;
      }
      return null;
    }
    return VoiceMatch.date(heard, _days);
  }

  Future<bool> _onVoice(String heard) async {
    if (VoiceMatch.hasAny(heard, ['다음달'])) {
      if (_canNext) {
        _moveMonth(1);
      } else {
        sayChoice(context, '', sentence: '더 넘길 달이 없어요.');
      }
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['지난달', '이전달', '앞달'])) {
      if (_canPrev) {
        _moveMonth(-1);
      } else {
        sayChoice(context, '', sentence: '더 넘길 달이 없어요.');
      }
      return true;
    }
    final d = _dateFromVoice(heard);
    if (d == null) return false;
    _pick(d);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final date = _draft.date!;
    return TrainKioskScaffold(
      guide: '언제 가시나요? 날짜를 누르고 확인을 눌러 주세요.',
      step: 2,
      summary: trainSummary(_draft, 2),
      layout: _draft.layout,
      onVoice: _onVoice,
      onConfirm: _goNext,
      bottom: TrainConfirmButton(
        label: '${dateText(date)} · 확인',
        onPressed: _goNext,
      ),
      // 미션 배너가 붙거나 글씨를 키우면 달력이 다 들어가지 않는다.
      // 그럴 때 날짜 칸을 누르기 어렵게 줄이지 않고, 화면을 내려서 볼 수 있게 한다.
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, _bodyPadding, 20, _bodyPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _QuickDay(
                      title: '오늘',
                      date: _today,
                      selected: _sameDay(date, _today),
                      onPressed: () => _pick(_today),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickDay(
                      title: '내일',
                      date: _days[1],
                      selected: _sameDay(date, _days[1]),
                      onPressed: () => _pick(_days[1]),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _calendar(date, _cellHeight(context, box.maxHeight)),
            ],
          ),
        ),
      ),
    );
  }

  /// 날짜 한 칸의 높이. 화면에 자리가 넉넉하면 남는 높이를 나눠 쓰고(최대 [_maxCell]),
  /// 모자라면 [_minCell]보다 작아지지 않는다(그때는 화면이 내려간다).
  double _cellHeight(BuildContext context, double bodyHeight) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // 날짜 칸 말고 화면에 있는 것들의 높이(오늘·내일 단추, 달 넘기기 줄, 요일 줄, 여백).
    final others = _bodyPadding * 2 + 64 + 12 + 22 + 44 + 6 + 22 * scale + 6;
    final rows = _rowsOf(_month);
    final cell = (bodyHeight - others - (rows - 1) * _rowGap) / rows;
    return cell.clamp(_minCell, _maxCell).toDouble();
  }

  /// [month]의 달력이 몇 줄인지(일요일부터).
  static int _rowsOf(DateTime month) {
    final offset = month.weekday % 7; // 1일이 무슨 요일인지(일요일 = 0)
    final count = DateTime(month.year, month.month + 1, 0).day;
    return ((offset + count) / 7).ceil();
  }

  /// 밝은 종이 달력 판: 달 넘기기 줄, 요일 줄, 날짜 칸([cellH] 높이).
  Widget _calendar(DateTime selected, double cellH) {
    final tone = trainTone(context);
    final primary = tone.accent;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        color: trainCardFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tone.border, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _monthButton(Icons.chevron_left, '지난달',
                  _canPrev ? () => _moveMonth(-1) : null),
              Expanded(
                child: Text(
                  '${_month.year}년 ${_month.month}월',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: ToneColors.ink,
                  ),
                ),
              ),
              _monthButton(Icons.chevron_right, '다음 달',
                  _canNext ? () => _moveMonth(1) : null),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (i, w) in const ['일', '월', '화', '수', '목', '금', '토'].indexed)
                Expanded(
                  child: Text(
                    w,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: i == 0
                          ? _sundayColor
                          : (i == 6 ? primary : ToneColors.mutedInk),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _dayGrid(cellH, selected),
        ],
      ),
    );
  }

  /// 달 넘기기: 옅은 둥근 단추 안에 동그란 화살표.
  Widget _monthButton(IconData icon, String label, VoidCallback? onPressed) {
    final tone = trainTone(context);
    final on = onPressed != null;
    return SizedBox(
      width: 52,
      height: 44,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: Size.zero,
          padding: EdgeInsets.zero,
          backgroundColor: tone.fill,
          disabledBackgroundColor: trainOffFill,
          side: BorderSide(color: on ? tone.border : trainOffLine, width: 1.2),
          shape: const StadiumBorder(),
        ),
        onPressed: onPressed,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? tone.accent : trainOffLine,
          ),
          child: Icon(icon, size: 24, color: Colors.white, semanticLabel: label),
        ),
      ),
    );
  }

  /// 날짜 칸(일요일부터). 한 칸의 높이는 [cellH].
  Widget _dayGrid(double cellH, DateTime selected) {
    final offset = _month.weekday % 7; // 1일이 무슨 요일인지(일요일 = 0)
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final rows = _rowsOf(_month);
    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : _rowGap),
            child: SizedBox(
              height: cellH,
              child: Row(
                children: [
                  for (var c = 0; c < 7; c++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _cell(r * 7 + c - offset + 1, count, selected),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// [day]일 칸. 그달 날짜가 아니면 빈칸(null).
  Widget? _cell(int day, int count, DateTime selected) {
    if (day < 1 || day > count) return null;
    final d = DateTime(_month.year, _month.month, day);
    final canPick = !d.isBefore(_today) && !d.isAfter(_last);
    return _DayCell(
      date: d,
      selected: _sameDay(d, selected),
      isToday: _sameDay(d, _today),
      onPressed: canPick ? () => _pick(d) : null,
    );
  }
}

/// 오늘·내일 단추. 위에 "오늘", 아래에 날짜.
class _QuickDay extends StatelessWidget {
  const _QuickDay({
    required this.title,
    required this.date,
    required this.selected,
    required this.onPressed,
  });

  final String title;
  final DateTime date;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tone = trainTone(context);
    final primary = tone.accent;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 60),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        backgroundColor: selected ? primary : tone.fill,
        foregroundColor: selected ? Colors.white : primary,
        side: BorderSide(
          color: selected ? primary : tone.border,
          width: selected ? 2.5 : 1.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            Text(dateText(date), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

/// 달력 한 칸. 고를 수 없는 날([onPressed]가 null)은 회색 숫자만.
class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.isToday,
    required this.onPressed,
  });

  final DateTime date;
  final bool selected;
  final bool isToday;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (onPressed == null) {
      return Center(
        child: Text(
          '${date.day}',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: _offColor),
        ),
      );
    }
    final tone = trainTone(context);
    final primary = tone.accent;
    final dayColor = date.weekday == DateTime.sunday
        ? _sundayColor
        : (date.weekday == DateTime.saturday ? primary : _inkColor);
    return Semantics(
      label: spokenDate(date),
      selected: selected,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: Size.zero,
          padding: EdgeInsets.zero,
          backgroundColor: selected ? primary : Colors.white,
          foregroundColor: selected ? Colors.white : dayColor,
          side: BorderSide(
            color: selected ? primary : tone.border,
            width: selected ? 2.5 : 1.2,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: onPressed,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${date.day}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              if (isToday)
                const Text('오늘', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}