import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/practice_flow.dart';
import '../../data/models.dart';
import '../../data/train_repository.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'date_people_screen.dart';
import 'departure_screen.dart';

/// 기차 연습 4단계: 열차 선택. 다음(좌석·결제)은 이후 작업.
class TrainListScreen extends StatefulWidget {
  const TrainListScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<TrainListScreen> createState() => _TrainListScreenState();
}

class _TrainListScreenState extends State<TrainListScreen> {
  late final Future<List<Train>> _future = trainRepository.fetchTrains(
    from: widget.draft.departure!,
    to: widget.draft.arrival!,
    date: widget.draft.date!,
  );

  void _confirm(Train t) {
    widget.draft.train = t;
    final d = widget.draft;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('선택한 열차', style: TextStyle(fontSize: 26)),
        content: Text(
          '${d.departure!.name} → ${d.arrival!.name}\n'
          '${formatDate(d.date!)} ${t.departTime} 출발\n'
          '${t.type} ${t.number}열차 · ${d.totalPeople}명\n\n'
          '좌석 선택과 결제 화면은 다음 단계에서 만들어요.',
          style: const TextStyle(fontSize: 20),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('다시 고르기', style: TextStyle(fontSize: 20)),
          ),
          TextButton(
            onPressed: () {
              final navigator = Navigator.of(context)..pop();
              exitPracticeFlow(navigator);
            },
            child: const Text('끝내기', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    return KioskScaffold(
      title: '${d.departure!.name} → ${d.arrival!.name}',
      guide: '타실 열차를 골라 주세요.',
      step: 4,
      totalSteps: DepartureScreen.totalSteps,
      body: FutureBuilder<List<Train>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final trains = snap.data!;
                    if (trains.isEmpty) {
            return const Center(
              child: Text(
                '이 날짜에는 열차가 없어요.\n다른 날짜를 골라 주세요.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppTheme.pagePadding),
            itemCount: trains.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _TrainCard(
              train: trains[i],
              onTap: trains[i].isSoldOut ? null : () => _confirm(trains[i]),
            ),
          );
        },
      ),
    );
  }
}

class _TrainCard extends StatelessWidget {
  const _TrainCard({required this.train, required this.onTap});

  final Train train;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soldOut = train.isSoldOut;
    return Card(
      color: soldOut ? Colors.grey.shade200 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: soldOut ? Colors.grey : AppTheme.primary, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${train.type} ${train.number}',
                        style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 4),
                    Text('${train.departTime} → ${train.arriveTime}',
                        style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text(won(train.adultPrice),
                        style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
              Text(
                soldOut ? '매진' : '남은 좌석\n${train.seatsLeft}석',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: soldOut ? Colors.red : AppTheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
