import 'package:material_ui/material_ui.dart';

import '../../core/kiosk_layout_picker.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/hospital_models.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/practice_tone.dart';
import 'hospital_identify_screen.dart';
import 'hospital_panel.dart';

/// 병원 연습 1단계. 한 번 방문한 창구는 업무를 다시 고르더라도 같은 배치를 쓴다.
class HospitalHomeScreen extends StatefulWidget {
  const HospitalHomeScreen({super.key, this.layout});

  final HospitalLayout? layout;

  @override
  State<HospitalHomeScreen> createState() => _HospitalHomeScreenState();
}

class _HospitalHomeScreenState extends State<HospitalHomeScreen> {
  static final _layouts = KioskLayoutPicker<HospitalLayout>(
    HospitalLayout.values,
  );
  late final _layout = widget.layout ?? _layouts.next();

  void _open(_HospitalTask task) {
    sayChoice(context, task.title);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HospitalIdentifyScreen(
          visit: HospitalVisit(
            service: task.service,
            hasReservation: task == _HospitalTask.reservation,
            layout: _layout,
          ),
        ),
      ),
    );
  }

  Future<bool> _onVoice(String heard) async {
    if (VoiceMatch.hasAny(heard, ['예약없이', '예약이없', '당일접수'])) {
      _open(_HospitalTask.reception);
      return true;
    }
    for (final task in _HospitalTask.values) {
      if (VoiceMatch.hasAny(heard, task.spoken)) {
        _open(task);
        return true;
      }
    }
    return false;
  }

  Widget _section(String title, _HospitalTask first, _HospitalTask second) {
    final desk = _layout == HospitalLayout.desks;
    final label = Semantics(
      header: true,
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: HospitalTone.slate,
        ),
      ),
    );
    final actions = HospitalChoices(
      minPairWidth: switch (_layout) {
        HospitalLayout.grouped => 450,
        HospitalLayout.tiles => 330,
        HospitalLayout.desks => null,
      },
      children: [
        for (final task in [first, second])
          _TaskButton(task: task, layout: _layout, onTap: () => _open(task)),
      ],
    );
    final stacked = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [label, const SizedBox(height: 8), actions],
    );
    if (!desk) return stacked;
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(22) / 22;
        if (box.maxWidth < 320 * scale) return stacked;
        return Table(
          columnWidths: {
            0: FixedColumnWidth(78 * scale),
            1: const FixedColumnWidth(10),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
          children: [
            TableRow(
              children: [
                Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: HospitalTone.reception(context).fill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: HospitalTone.reception(context).border,
                    ),
                  ),
                  child: label,
                ),
                const SizedBox.shrink(),
                actions,
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '외래 무인창구',
      brand: '연습병원',
      brandIcon: Icons.local_hospital,
      guide: '연습할 업무를 선택해 주세요.',
      keepGuideEndingTogether: true,
      showMic: true,
      stepName: '외래 무인창구',
      onVoice: _onVoice,
      body: HospitalPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/hospital/reception.jpg'),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Color(0xaa102d43),
                      BlendMode.srcOver,
                    ),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    const title = '외래 무인창구';
                    final style = DefaultTextStyle.of(context).style.copyWith(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    );
                    final width = TextPainter.computeWidth(
                      text: TextSpan(text: title, style: style),
                      textDirection: Directionality.of(context),
                      textScaler: MediaQuery.textScalerOf(context),
                    );
                    return Text(
                      width <= box.maxWidth ? title : '외래\n무인창구',
                      semanticsLabel: title,
                      style: style,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            HospitalChoices(
              minPairWidth: _layout == HospitalLayout.desks ? 600 : null,
              gap: 16,
              children: [
                _section(
                  '진료 전',
                  _HospitalTask.reservation,
                  _HospitalTask.reception,
                ),
                _section(
                  '진료 후',
                  _HospitalTask.payment,
                  _HospitalTask.certificate,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// 음성 일치 우선순위: '진료비 수납'의 '진료'가 당일 접수로 연결되지 않게 한다.
enum _HospitalTask {
  reservation(
    '예약 확인',
    '도착 확인',
    Icons.event_available,
    HospitalService.reception,
    ['예약', '도착확인'],
  ),
  payment('진료비 수납', '카드로 납부', Icons.credit_card, HospitalService.payment, [
    '수납',
    '납부',
    '진료비',
    '결제',
    '계산',
  ]),
  certificate(
    '서류 발급',
    '처방전 출력',
    Icons.print_outlined,
    HospitalService.certificate,
    ['서류', '처방전', '발급', '출력'],
  ),
  reception(
    '진료 접수',
    '예약 없이 접수',
    Icons.assignment_outlined,
    HospitalService.reception,
    ['접수', '진료'],
  );

  const _HospitalTask(
    this.title,
    this.subtitle,
    this.icon,
    this.service,
    this.spoken,
  );
  final String title, subtitle;
  final IconData icon;
  final HospitalService service;
  final List<String> spoken;
}

class _TaskButton extends StatelessWidget {
  const _TaskButton({
    required this.task,
    required this.layout,
    required this.onTap,
  });
  final _HospitalTask task;
  final HospitalLayout layout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reception = task.service == HospitalService.reception;
    final ink = reception ? HospitalTone.navy : HospitalTone.teal;
    final tone = reception
        ? HospitalTone.reception(context)
        : HospitalTone.payment(context);
    final tile = layout == HospitalLayout.tiles;
    // 좁은 폭에서도 업무명이 한 줄에 남도록 줄 배치의 동그라미는 원래 아이콘 자리만큼만 쓴다.
    final icon = HospitalTone.iconDot(
      context,
      task.icon,
      ink,
      size: tile ? 52 : 34,
    );
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: tile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          task.title,
          textAlign: tile ? TextAlign.center : TextAlign.start,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          task.subtitle,
          textAlign: tile ? TextAlign.center : TextAlign.start,
          style: const TextStyle(fontSize: 16, color: ToneColors.mutedInk),
        ),
      ],
    );
    return Semantics(
      button: true,
      child: Material(
        color: tone.fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: tone.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: tile
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [icon, const SizedBox(height: 8), text],
                  )
                : Row(
                    children: [
                      if (layout == HospitalLayout.grouped) ...[
                        icon,
                        const SizedBox(width: 6),
                      ],
                      Expanded(child: text),
                      if (layout == HospitalLayout.desks) ...[
                        const SizedBox(width: 8),
                        ToneDot(
                          icon: Icons.arrow_forward_rounded,
                          color: ink,
                          size: 32,
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
