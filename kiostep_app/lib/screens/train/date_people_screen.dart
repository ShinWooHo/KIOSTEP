import 'package:material_ui/material_ui.dart';
import '../../core/app_theme.dart';
import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'departure_screen.dart';
import 'train_list_screen.dart';
import '../../core/voice_match.dart';

/// 기차 연습 3단계: 날짜와 인원.
class DatePeopleScreen extends StatefulWidget {
  const DatePeopleScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<DatePeopleScreen> createState() => _DatePeopleScreenState();
}

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String formatDate(DateTime d) =>
    '${d.month}월 ${d.day}일 (${_weekdays[d.weekday - 1]})';

class _DatePeopleScreenState extends State<DatePeopleScreen> {
  late final List<DateTime> _days;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _days = List.generate(7, (i) => today.add(Duration(days: i)));
    widget.draft.date ??= today;
  }

  void _search() => Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => TrainListScreen(draft: widget.draft),
  ));

  Future<bool> _onVoice(String heard) async {
    final draft = widget.draft;
    final date = VoiceMatch.date(heard, _days);
    final p = VoiceMatch.people(heard);
    final saidPeople = p.adults != null || p.children != null || p.seniors != null;
    final saidSearch = VoiceMatch.hasAny(heard, ['조회', '다음', '검색', '찾아']);
    if (date == null && !saidPeople && !saidSearch) return false;

    setState(() {
      if (date != null) draft.date = date;
      if (saidPeople) {
        draft.adults = (p.adults ?? 0).clamp(0, 9);
        draft.children = (p.children ?? 0).clamp(0, 9);
        draft.seniors = (p.seniors ?? 0).clamp(0, 9);
      }
    });
    if (draft.totalPeople == 0 || !mounted) return false;
    _search();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final theme = Theme.of(context);
    return KioskScaffold(
      showMic: true,
      onVoice: _onVoice,
      title: '기차표 예매 연습',
      guide: '언제, 몇 분이 가시나요?',
      step: 3,
      totalSteps: DepartureScreen.totalSteps,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          Text('날짜', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final d in _days)
                ChoiceChip(
                  label: Text(
                    d == _days.first ? '오늘\n${formatDate(d)}' : formatDate(d),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20),
                  ),
                  padding: const EdgeInsets.all(12),
                  selected: draft.date == d,
                  onSelected: (_) => setState(() => draft.date = d),
                ),
            ],
          ),
          const SizedBox(height: 28),
          Text('인원', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 12),
          _Counter(
            label: '어른',
            value: draft.adults,
            onChanged: (v) => setState(() => draft.adults = v),
          ),
          _Counter(
            label: '어린이',
            value: draft.children,
            onChanged: (v) => setState(() => draft.children = v),
          ),
          _Counter(
            label: '경로 (만 65세 이상)',
            value: draft.seniors,
            onChanged: (v) => setState(() => draft.seniors = v),
          ),
        ],
      ),
      bottom: ElevatedButton(
        onPressed: draft.totalPeople == 0 ? null : _search,
        child: Text('총 ${draft.totalPeople}명 · 열차 조회'),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.titleLarge),
          ),
          IconButton.outlined(
            iconSize: 32,
            icon: const Icon(Icons.remove),
            onPressed: value > 0 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 56,
            child: Text('$value',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium),
          ),
          IconButton.outlined(
            iconSize: 32,
            icon: const Icon(Icons.add),
            onPressed: value < 9 ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}
