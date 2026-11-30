import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/hospital_models.dart';
import '../../data/mock/mock_hospital_data.dart';

import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/korean_guide_text.dart';
import 'hospital_done_screen.dart';

import 'hospital_panel.dart';

class HospitalConfirmScreen extends StatelessWidget {
  const HospitalConfirmScreen({super.key, required this.visit});

  final HospitalVisit visit;

  @override
  Widget build(BuildContext context) {
    final service = visit.service;
    final (title, guide, detail, action, step) = switch (service) {
      HospitalService.reception => (
        '예약 내역',
        '예약 내역을 확인하고 도착을 알려 주세요.',
        '오늘 ${MockHospitalData.appointmentTime}',
        '도착 확인',
        3,
      ),
      HospitalService.payment => (
        '진료비 확인',
        '진료 내역과 납부할 금액을 확인해 주세요.',
        '외래 수납 내역 · 1건',
        '카드 결제로 이동',
        3,
      ),
      HospitalService.certificate => (
        '발급 내역 확인',
        '출력할 서류를 확인해 주세요.',
        '오늘 · 내과 외래 처방전 1장',
        '처방전 출력',
        3,
      ),
    };
    final theme = Theme.of(context);
    return HospitalStep(
      title: title,
      guide: guide,
      step: step,
      service: service,
      bottom: ElevatedButton(
        onPressed: () {
          if (service == HospitalService.reception) {
            visit.department = MockHospitalData.reservedDepartment;
          }
          final route = MaterialPageRoute<void>(
            builder: (_) => service == HospitalService.payment
                ? _HospitalCardScreen(visit: visit)
                : HospitalDoneScreen(visit: visit),
          );
          if (service == HospitalService.payment) {
            Navigator.of(context).push(route);
          } else {
            Navigator.of(context).pushReplacement(route);
          }
        },
        child: Text(action),
      ),
      children: [
        if (service == HospitalService.payment) const _PaymentSummary(),
        if (service == HospitalService.reception)
          Text('오늘의 외래 예약 · 1건', style: theme.textTheme.labelLarge),
        Text(detail, style: theme.textTheme.titleLarge),
        if (service == HospitalService.reception) ...[
          const Divider(),
          ListTile(
            leading: const Icon(Icons.calendar_month),
            title: Text('${MockHospitalData.reservedDepartment.name} · 재진'),
            subtitle: const Text('예약 상태  ·  도착 확인 전'),
          ),
          const _DetailRow(label: '진료 장소', value: MockHospitalData.clinicRoom),
          const KoreanGuideText('도착 확인 후 진료실 앞에서 기다려 주세요.'),
        ],
        if (service == HospitalService.payment) ...[
          const Divider(),
          _DetailRow(
            label: '진료일',
            value: MaterialLocalizations.of(context)
                .formatCompactDate(DateTime.now()),
          ),
          const _DetailRow(label: '진료과', value: '내과 · 외래'),
          const _DetailRow(label: '원외 처방전', value: '발급 1장'),
          _DetailRow(
            label: '총 진료비',
            value: won(
              MockHospitalData.patientAmount + MockHospitalData.insuranceAmount,
            ),
          ),
          _DetailRow(
            label: '보험 부담금',
            value: won(MockHospitalData.insuranceAmount),
          ),
        ],
      ],
    );
  }
}

class _PaymentSummary extends StatelessWidget {
  const _PaymentSummary();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xffe8f4f0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _DetailRow(label: '환자', value: '연습 환자'),
            const Divider(),
            _DetailRow(
              label: '납부할 금액',
              value: won(MockHospitalData.patientAmount),
              emphasis: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// 폭이 부족하면 값 전체가 다음 줄로 이동한다.
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasis = false,
  });
  final String label;
  final String value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 14,
      runSpacing: 4,
      children: [
        Text(label, style: theme.bodyLarge),
        Text(value, style: emphasis ? theme.headlineSmall : theme.titleMedium),
      ],
    );
  }
}

class _HospitalCardScreen extends StatefulWidget {
  const _HospitalCardScreen({required this.visit});

  final HospitalVisit visit;

  @override
  State<_HospitalCardScreen> createState() => _HospitalCardScreenState();
}

class _HospitalCardScreenState extends State<_HospitalCardScreen> {
  static const travel = 98.0;
  double offset = 0;
  bool inserted = false;
  bool dragging = false;
  bool retry = false;

  void settle(bool accepted) {
    setState(() {
      dragging = false;
      inserted = accepted;
      retry = !accepted;
      offset = accepted ? travel : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HospitalStep(
      title: '카드 결제',
      guide: inserted
          ? '결제가 끝났어요. 카드를 회수해 주세요.'
          : retry
          ? '카드를 조금 더 아래로 밀어 주세요.'
          : '연습 카드를 잡고 아래 투입구로 밀어 주세요.',
      step: 4,
      service: widget.visit.service,
      bottom: inserted
          ? ElevatedButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => HospitalDoneScreen(visit: widget.visit),
                ),
              ),
              child: const Text('카드 회수 · 서류 받기'),
            )
          : TextButton(
              onPressed: () => settle(true),
              child: const Text('버튼으로 카드 넣기'),
            ),
      children: [
        const _PaymentSummary(),
        const _DetailRow(label: '결제 조건', value: '신용카드 일시불'),
        SizedBox(
          height: 245,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              AnimatedPositioned(
                top: offset,
                duration: dragging
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: GestureDetector(
                  key: const ValueKey('hospital-payment-card'),
                  onVerticalDragStart: inserted
                      ? null
                      : (_) => setState(() => dragging = true),
                  onVerticalDragUpdate: inserted
                      ? null
                      : (event) => setState(() {
                          offset = (offset + event.delta.dy).clamp(0.0, travel);
                        }),
                  onVerticalDragEnd: inserted
                      ? null
                      : (_) => settle(offset >= travel * 0.75),
                  onVerticalDragCancel: inserted ? null : () => settle(false),
                  child: Container(
                    width: 152,
                    height: 102,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xff11594f),
                      image: const DecorationImage(
                        image: AssetImage('assets/hospital/practice_card.jpg'),
                        fit: BoxFit.cover,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '연습 카드',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 145,
                child: Container(
                  width: 220,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xff243646),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 8,
                        color: inserted
                            ? Colors.lightGreenAccent
                            : Colors.black,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        inserted ? '승인 완료' : '카드 투입구',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HospitalStep extends StatelessWidget {
  const HospitalStep({
    super.key,
    required this.title,
    required this.guide,
    required this.step,
    required this.service,
    required this.children,
    this.bottom,
  });

  final String title;
  final String guide;
  final int step;
  final HospitalService service;
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: title,
      brand: '연습병원',
      brandIcon: Icons.local_hospital,
      guide: guide,
      step: step,
      totalSteps: service.totalSteps,
      keepGuideEndingTogether: true,
      body: HospitalPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '외래 무인창구 · $step/${service.totalSteps}단계',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const Divider(height: 24),
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0) const SizedBox(height: 12),
              children[index],
            ],
          ],
        ),
      ),
      bottom: bottom,
    );
  }
}
