import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/kiosk_layout_picker.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/hospital_models.dart';
import '../../widgets/kiosk_scaffold.dart';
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
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppTheme.heading,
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
                    color: const Color(0xfff2f5f5),
                    borderRadius: BorderRadius.circular(10),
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
                constraints: const BoxConstraints(minHeight: 104),
                alignment: Alignment.bottomLeft,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/hospital/reception.jpg'),
                    fit: BoxFit.cover,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xeb17374c),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        const title = '외래 무인창구';
                        final style = DefaultTextStyle.of(context).style
                            .copyWith(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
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
    final ink = reception ? const Color(0xff163e61) : const Color(0xff11594f);
    final tile = layout == HospitalLayout.tiles;
    final icon = Icon(task.icon, color: ink, size: tile ? 34 : 28);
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
          style: const TextStyle(fontSize: 16, color: AppTheme.body),
        ),
      ],
    );
    return Semantics(
      button: true,
      child: Material(
        color: reception ? const Color(0xffeff5f8) : AppTheme.practiceSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: reception
                ? const Color(0xffc5d7e3)
                : AppTheme.practiceBorder,
          ),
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
                        const SizedBox(width: 10),
                      ],
                      Expanded(child: text),
                      if (layout == HospitalLayout.desks)
                        const Icon(Icons.chevron_right),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
