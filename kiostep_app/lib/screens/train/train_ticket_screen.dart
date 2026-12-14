import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/models.dart';
import '../../widgets/credit_result_box.dart';
import '../../widgets/mission_result_box.dart';
import '../../widgets/practice_tone.dart';
import 'train_kiosk.dart';

const Color _mutedColor = ToneColors.mutedInk;
const Color _doneColor = Color(0xFF1E6B45);

/// 기차 키오스크 마지막: 종이 승차권(연습). 결제가 끝나서 뒤로 갈 수 없다.
class TrainTicketScreen extends StatelessWidget {
  const TrainTicketScreen({
    super.key,
    required this.draft,
    this.grade,
    this.credit,
    this.creditAmount = 0,
    this.reserved = false,
  });

  final TrainBookingDraft draft;

  /// 예약한 승차권 찾기로 뽑은 표인지. 전에 사 둔 표라서 결제 단계 없이 예약 내역에서 바로 온다.
  final bool reserved;

  /// 미션 채점 결과. 미션 중이 아니면 null.
  final MissionGrade? grade;

  /// F-CR02 서버가 알려 줄 크레딧 결과. 미션 중이 아니면 null.
  /// 서버 답을 기다리는 동안에는 아무것도 보여 주지 않는다.
  final Future<MissionCredit?>? credit;

  /// 이 미션에 걸린 크레딧.
  final int creditAmount;

  /// 챙길 것 안내. 방금 카드로 냈으면 카드도 챙긴다.
  String get _takeText => draft.payMethod == PayMethod.card && !reserved
      ? '승차권과 카드를 꼭 챙기세요.'
      : '승차권을 꼭 챙기세요.';

  @override
  Widget build(BuildContext context) {
    final t = draft.train!;
    final tone = trainTone(context);
    final primary = tone.accent;
    final grade = this.grade;
    // 미션 중에 예약한 승차권을 찾았으면, 미션(승차권 사기)을 이어서 하게 첫 화면으로 돌려보낸다.
    final backToMission = reserved && currentMission.value != null;
    void done() =>
        backToMission ? backToTrainStart(context) : leaveTrainKiosk(context);
    return TrainKioskScaffold(
      guide: reserved
          ? '예약한 승차권이 나왔어요. $_takeText'
          : '승차권이 나왔어요. $_takeText',
      step: reserved ? null : 7,
      summary: reserved ? '예약한 승차권을 찾았어요' : '결제가 끝났어요',
      layout: draft.layout,
      summaryDone: true,
      canGoBack: false,
      backBlockedText: reserved
          ? '승차권을 뽑아서 뒤로 갈 수 없어요'
          : '결제가 끝나서 뒤로 갈 수 없어요',
      onConfirm: done,
      bottom: ElevatedButton(
        style: trainBottomButton(context),
        onPressed: done,
        child: Text(backToMission ? '첫 화면으로 · 미션 계속하기' : '처음으로'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 미션 중에는 승차권보다 미션 성공/실패가 먼저 보여야 한다.
            if (grade != null) ...[
              MissionResultBox(
                grade: grade,
                okText: '미션대로 표를 샀어요.',
                failText: '미션과 다른 표를 샀어요.',
              ),
              const SizedBox(height: 14),
              if (credit != null)
                FutureBuilder<MissionCredit?>(
                  future: credit,
                  builder: (context, snapshot) {
                    final result = snapshot.data;
                    if (result == null || result == MissionCredit.none) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: CreditResultBox(credit: result, amount: creditAmount),
                    );
                  },
                ),
            ],
            if (backToMission) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: ToneColors.mission.fill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ToneColors.mission.border),
                ),
                child: const Text(
                  '지금 미션은 "승차권 사기"로 해요. 첫 화면으로 돌아가 승차권 사기를 눌러 주세요.',
                  style: TextStyle(fontSize: 18, height: 1.5, color: ToneColors.ink),
                ),
              ),
              const SizedBox(height: 14),
            ],
            const Text(
              '승차권이 나왔어요!',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: _doneColor),
            ),
            const SizedBox(height: 4),
            Text(_takeText, style: const TextStyle(fontSize: 19, color: ToneColors.ink)),
            const SizedBox(height: 12),
            _ticket(t, primary, tone),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: PracticePalette.of(context).credit.fill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: PracticePalette.of(context).credit.border,
                ),
              ),
              child: const Text(
                '타는 곳 번호는 역 안 전광판에서 볼 수 있어요. 출발 10분 전까지 가 계세요.',
                style: TextStyle(fontSize: 18, height: 1.5, color: ToneColors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 종이 승차권 모양(따뜻한 종이 바탕, 옅은 파랑 테두리).
  Widget _ticket(Train t, Color primary, ToneColors tone) {
    final d = draft.date!;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: Color.lerp(trainCardFill, primary, .03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tone.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TonePill('승차권 (연습)', tone: tone),
              Flexible(
                child: Text(
                  '${d.year}년 ${dateText(d)}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 16, color: _mutedColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _stop(draft.departure!.name, t.departTime, primary)),
              TrainArrowDot(icon: Icons.arrow_forward, color: primary, size: 34),
              Expanded(
                child: _stop(
                  draft.arrival!.name,
                  '${t.arriveTime}${t.arrivesNextDay ? ' (+1)' : ''}',
                  primary,
                ),
              ),
            ],
          ),
          _dashes(tone.border),
          _infoRow('열차', '${t.label} · ${draft.seatClass.label}'),
          _infoRow('자리', seatText(draft)),
          _infoRow('인원', '${draft.peopleText} · ${won(draft.totalPrice)}'),
          if (reserved) _infoRow('결제', '살 때 결제했어요'),
        ],
      ),
    );
  }

  /// 역 이름과 시각.
  Widget _stop(String name, String time, Color primary) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: ToneColors.ink,
            ),
          ),
        ),
        Text(
          time,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primary),
        ),
      ],
    );
  }

  /// 승차권을 자르는 점선(높이 22, 구분선 자리).
  Widget _dashes(Color color) => SizedBox(
    height: 22,
    child: LayoutBuilder(
      builder: (context, box) {
        final n = (box.maxWidth / 10).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < n; i++)
              Container(width: 5, height: 1.5, color: color),
          ],
        );
      },
    ),
  );

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(label, style: const TextStyle(fontSize: 18, color: _mutedColor)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: ToneColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}