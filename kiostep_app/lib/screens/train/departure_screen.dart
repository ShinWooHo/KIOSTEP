import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'arrival_screen.dart';
import 'station_picker.dart';

/// 기차 연습 1단계: 출발역 선택.
class DepartureScreen extends StatefulWidget {
  const DepartureScreen({super.key});

  static const int totalSteps = 4;

  @override
  State<DepartureScreen> createState() => _DepartureScreenState();
}

class _DepartureScreenState extends State<DepartureScreen> {
  final _draft = TrainBookingDraft();

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '기차표 예매 연습',
      guide: '어디에서 출발하시나요?',
      step: 1,
      totalSteps: DepartureScreen.totalSteps,
      showMic: true,
      body: StationPicker(
        selected: _draft.departure,
        onSelected: (s) => setState(() => _draft.departure = s),
      ),
      bottom: ElevatedButton(
        onPressed: _draft.departure == null
            ? null
            : () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ArrivalScreen(draft: _draft),
                )),
        child: Text(_draft.departure == null
            ? '출발역을 골라 주세요'
            : '${_draft.departure!.name}에서 출발 · 다음'),
      ),
    );
  }
}
