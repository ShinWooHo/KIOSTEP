import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/practice_flow.dart';
import '../../core/voice_match.dart';
import '../../data/models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'date_people_screen.dart';

/// 기차 연습 마지막: 모의 승차권(QR). 실제 결제·발권은 하지 않습니다.
class TrainTicketScreen extends StatefulWidget {
  const TrainTicketScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<TrainTicketScreen> createState() => _TrainTicketScreenState();
}

class _TrainTicketScreenState extends State<TrainTicketScreen> {
  late final int _car;
  late final List<String> _seats;
  late final String _ticketNo;

  @override
  void initState() {
    super.initState();
    final rnd = Random();
    final d = widget.draft;
    _car = rnd.nextInt(8) + 1; // 1~8호차 (연습용 임의 배정)
    final row = rnd.nextInt(15) + 1; // 1~15열
    const cols = ['A', 'B', 'C', 'D'];
    _seats = [
      for (var i = 0; i < d.totalPeople; i++) '${row + i ~/ 4}${cols[i % 4]}',
    ];
    _ticketNo = '${d.date!.year}${_two(d.date!.month)}${_two(d.date!.day)}'
        '-${d.train!.number}-${rnd.nextInt(9000) + 1000}';
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// 어린이 50%, 경로 30% 할인 (연습용 단순 계산)
  int get _totalPrice {
    final d = widget.draft;
    final p = d.train!.adultPrice;
    return d.adults * p + (d.children * p * 0.5).round() + (d.seniors * p * 0.7).round();
  }

  String get _peopleText {
    final d = widget.draft;
    return [
      if (d.adults > 0) '어른 ${d.adults}',
      if (d.children > 0) '어린이 ${d.children}',
      if (d.seniors > 0) '경로 ${d.seniors}',
    ].join(' · ');
  }

  void _goHome() => exitPracticeFlow(Navigator.of(context));

  Future<bool> _onVoice(String heard) async {
    if (!VoiceMatch.hasAny(heard, ['처음', '홈', '끝', '완료', '확인'])) return false;
    _goHome();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final t = d.train!;
    final theme = Theme.of(context);
    final qrData = 'KIOSTEP|$_ticketNo|${d.departure!.id}|${d.arrival!.id}'
        '|${t.departTime}|$_car|${_seats.join(',')}';

    return KioskScaffold(
      title: '승차권',
      guide: '예매가 끝났어요. 기차를 탈 때 이 QR코드를 보여 주세요.',
      showMic: true,
      onVoice: _onVoice,
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppTheme.primary, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text('${t.type} ${t.number}', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(formatDate(d.date!), style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _stop(theme, d.departure!.name, t.departTime)),
                      Icon(Icons.arrow_forward, size: 36, color: AppTheme.primary),
                      Expanded(
                        child: _stop(theme, d.arrival!.name,
                            t.arrivesNextDay ? '${t.arriveTime} (+1)' : t.arriveTime),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  _row(theme, '좌석', '$_car호차 ${_seats.join(', ')}'),
                  _row(theme, '인원', _peopleText),
                  _row(theme, '결제 금액', won(_totalPrice)),
                  const Divider(height: 32),
                  QrImageView(data: qrData, size: 200),
                  const SizedBox(height: 8),
                  Text('승차권 번호 $_ticketNo', style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ),
      bottom: ElevatedButton(
        onPressed: _goHome,
        child: const Text('처음으로'),
      ),
    );
  }

  Widget _stop(ThemeData theme, String name, String time) => Column(
    children: [
      Text(name, style: theme.textTheme.headlineMedium),
      Text(time, style: theme.textTheme.titleLarge),
    ],
  );

  Widget _row(ThemeData theme, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Text(label, style: theme.textTheme.bodyLarge),
        const SizedBox(width: 16),
        Expanded(
          child: Text(value,
              textAlign: TextAlign.right, style: theme.textTheme.titleLarge),
        ),
      ],
    ),
  );
}