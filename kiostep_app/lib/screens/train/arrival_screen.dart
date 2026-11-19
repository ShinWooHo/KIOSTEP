import 'package:material_ui/material_ui.dart';
import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'date_people_screen.dart';
import 'departure_screen.dart';
import 'station_picker.dart';
import '../../core/voice_match.dart';
import '../../data/train_repository.dart';

/// 기차 연습 2단계: 도착역 선택.
class ArrivalScreen extends StatefulWidget {
  const ArrivalScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<ArrivalScreen> createState() => _ArrivalScreenState();
}

class _ArrivalScreenState extends State<ArrivalScreen> {
  void _goNext() => Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => DatePeopleScreen(draft: widget.draft),
  ));

  Future<bool> _onVoice(String heard) async {
    final stations = await trainRepository.fetchStations();
    final s = VoiceMatch.station(heard, stations, exclude: widget.draft.departure);
    if (s == null || !mounted) return false;
    setState(() => widget.draft.arrival = s);
    _goNext();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return KioskScaffold(
      onVoice: _onVoice,
      title: '기차표 예매 연습',
      guide: '어디까지 가시나요?',
      step: 2,
      totalSteps: DepartureScreen.totalSteps,
      showMic: true,
      body: StationPicker(
        selected: draft.arrival,
        disabled: draft.departure,
        onSelected: (s) => setState(() => draft.arrival = s),
      ),
      bottom: ElevatedButton(
        onPressed: draft.arrival == null ? null : _goNext,
        child: Text(draft.arrival == null
            ? '도착역을 골라 주세요'
            : '${draft.arrival!.name}까지 · 다음'),
      ),
    );
  }
}
