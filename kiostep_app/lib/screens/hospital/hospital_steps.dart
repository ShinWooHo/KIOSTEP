import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/hospital_models.dart';
import '../../data/mock/mock_hospital_data.dart';

import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/korean_guide_text.dart';
import '../../widgets/practice_tone.dart';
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
    void confirm() {
      sayChoice(context, action);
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
    }

    final summary = [
      if (service == HospitalService.payment) const _PaymentSummary(),
      if (service == HospitalService.reception)
        Text('오늘의 외래 예약 · 1건', style: theme.textTheme.labelLarge),
      Text(detail, style: theme.textTheme.titleLarge),
    ];
    final details = [
      if (service == HospitalService.reception) ...[
        ListTile(
          leading: HospitalTone.iconDot(
            context,
            Icons.calendar_month,
            HospitalTone.navy,
          ),
          title: Text('${MockHospitalData.reservedDepartment.name} · 재진'),
          subtitle: const Text('예약 상태  ·  도착 확인 전'),
        ),
        const _DetailRow(label: '진료 장소', value: MockHospitalData.clinicRoom),
        const KoreanGuideText('도착 확인 후 진료실 앞에서 기다려 주세요.'),
      ],
      if (service == HospitalService.payment) ...[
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
    ];
    return HospitalStep(
      title: title,
      guide: guide,
      step: step,
      service: service,
      layout: visit.layout,
      // "확인", "도착", "결제", "출력"처럼 아래 단추의 말을 하면 누른 것과 같다.
      onVoice: (heard) async {
        if (!VoiceMatch.hasAny(heard, [
          '확인',
          '다음',
          '도착',
          '결제',
          '카드',
          '출력',
          '처방전',
          '맞아',
        ])) {
          return false;
        }
        confirm();
        return true;
      },
      bottom: ElevatedButton(onPressed: confirm, child: Text(action)),
      children: [
        if (visit.layout == HospitalLayout.grouped || details.isEmpty) ...[
          ...summary,
          if (details.isNotEmpty)
            Divider(color: HospitalTone.reception(context).border),
          ...details,
        ] else
          HospitalChoices(
            minPairWidth: 540,
            gap: 16,
            children: [
              // 수납 창구는 명세를 읽은 뒤 납부할 금액을 확인한다.
              if (visit.layout == HospitalLayout.desks &&
                  service == HospitalService.payment)
                HospitalChoices(minPairWidth: null, children: details),
              HospitalChoices(minPairWidth: null, children: summary),
              if (visit.layout != HospitalLayout.desks ||
                  service != HospitalService.payment)
                HospitalChoices(minPairWidth: null, children: details),
            ],
          ),
      ],
    );
  }
}

class _PaymentSummary extends StatelessWidget {
  const _PaymentSummary();

  @override
  Widget build(BuildContext context) {
    final tone = HospitalTone.payment(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _DetailRow(label: '환자', value: '연습 환자'),
            Divider(color: tone.border),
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
        Text(
          label,
          style: theme.bodyLarge?.copyWith(color: ToneColors.mutedInk),
        ),
        Text(
          value,
          style: (emphasis ? theme.headlineSmall : theme.titleMedium)?.copyWith(
            color: emphasis ? HospitalTone.teal : ToneColors.ink,
            fontWeight: emphasis ? FontWeight.w700 : null,
          ),
        ),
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
    sayChoice(
      context,
      '',
      sentence: accepted
          ? '카드를 넣었어요. 결제가 끝났어요. 이제 카드를 회수해 주세요.'
          : '카드를 조금 더 아래로 밀어 주세요.',
    );
    setState(() {
      dragging = false;
      inserted = accepted;
      retry = !accepted;
      offset = accepted ? travel : 0;
    });
  }

  void _takeOut() {
    sayChoice(context, '', sentence: '카드를 회수했어요. 서류가 나와요.');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => HospitalDoneScreen(visit: widget.visit),
      ),
    );
  }

  Future<bool> _onVoice(String heard) async {
    if (!inserted && VoiceMatch.hasAny(heard, ['카드', '넣', '꽂', '결제'])) {
      settle(true);
      return true;
    }
    if (inserted && VoiceMatch.hasAny(heard, ['회수', '빼', '뺐', '받', '서류'])) {
      _takeOut();
      return true;
    }
    return false;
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
      layout: widget.visit.layout,
      onVoice: _onVoice,
      bottom: inserted
          ? ElevatedButton(
              onPressed: _takeOut,
              child: const Text('카드 회수 · 서류 받기'),
            )
          : TextButton(
              onPressed: () => settle(true),
              child: const Text('버튼으로 카드 넣기'),
            ),
      children: [
        HospitalChoices(
          minPairWidth: widget.visit.layout == HospitalLayout.desks
              ? 510
              : null,
          children: [
            const HospitalChoices(
              minPairWidth: null,
              children: [
                _PaymentSummary(),
                _DetailRow(label: '결제 조건', value: '신용카드 일시불'),
              ],
            ),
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
                              offset = (offset + event.delta.dy).clamp(
                                0.0,
                                travel,
                              );
                            }),
                      onVerticalDragEnd: inserted
                          ? null
                          : (_) => settle(offset >= travel * 0.75),
                      onVerticalDragCancel: inserted
                          ? null
                          : () => settle(false),
                      child: Container(
                        width: 152,
                        height: 102,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: HospitalTone.teal,
                          image: const DecorationImage(
                            image: AssetImage(
                              'assets/hospital/practice_card.jpg',
                            ),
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
                        color: HospitalTone.terminal,
                        borderRadius: BorderRadius.circular(14),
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
        ),
      ],
    );
  }
}

/// 병원 화면 공통 틀. 마이크로 화면마다 정한 말([onVoice])과 "뒤로"를 알아듣는다.
class HospitalStep extends StatelessWidget {
  const HospitalStep({
    super.key,
    required this.title,
    required this.guide,
    required this.step,
    required this.service,
    required this.layout,
    required this.children,
    this.bottom,
    this.onVoice,
    this.track = true,
  });

  final String title;
  final String guide;
  final int step;
  final HospitalService service;
  final HospitalLayout layout;
  final List<Widget> children;
  final Widget? bottom;

  /// 화면마다 알아듣는 말. 알아들었으면 true.
  final Future<bool> Function(String heard)? onVoice;

  /// 미션 기록에 이 화면을 한 단계로 남길지. 끝난 뒤의 완료 화면은 남기지 않는다.
  final bool track;

  Future<bool> _handleVoice(BuildContext context, String heard) async {
    if (onVoice != null && await onVoice!(heard)) return true;
    if (!context.mounted) return false;
    if (VoiceMatch.hasAny(heard, ['뒤로', '이전'])) {
      sayChoice(context, '', sentence: '이전 화면으로 돌아가요');
      Navigator.of(context).maybePop();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final progress = Text(
      '외래 무인창구 · $step/${service.totalSteps}단계',
      style: text.labelLarge?.copyWith(color: HospitalTone.navy),
    );
    final heading = Semantics(
      header: true,
      child: Text(
        title,
        style: text.headlineSmall?.copyWith(
          color: ToneColors.ink,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final header = switch (layout) {
      HospitalLayout.grouped => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [progress, heading],
      ),
      HospitalLayout.tiles => Column(
        children: [heading, const SizedBox(height: 4), progress],
      ),
      HospitalLayout.desks => Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 4,
        children: [heading, progress],
      ),
    };
    return KioskScaffold(
      title: title,
      brand: '연습병원',
      brandIcon: Icons.local_hospital,
      guide: guide,
      step: step,
      totalSteps: service.totalSteps,
      keepGuideEndingTogether: true,
      showMic: true,
      stepName: track ? title : null,
      onVoice: (heard) => _handleVoice(context, heard),
      body: HospitalPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            Divider(height: 24, color: HospitalTone.reception(context).border),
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
