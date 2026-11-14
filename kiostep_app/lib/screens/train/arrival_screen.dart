import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'date_people_screen.dart';
import 'departure_screen.dart';
import 'station_picker.dart';

/// 기차 연습 2단계: 도착역 선택.
class ArrivalScreen extends StatefulWidget {
  const ArrivalScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<ArrivalScreen> createState() => _ArrivalScreenState();
}

class _ArrivalScreenState extends State<ArrivalScreen> {
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return KioskScaffold(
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
        onPressed: draft.arrival == null
            ? null
            : () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => DatePeopleScreen(draft: draft),
                )),
        child: Text(draft.arrival == null
            ? '도착역을 골라 주세요'
            : '${draft.arrival!.name}까지 · 다음'),
      ),
    );
  }
}
