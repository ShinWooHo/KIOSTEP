import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/hospital_models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'hospital_identify_screen.dart';
import 'hospital_panel.dart';

/// 병원 연습 1단계: 업무 선택 (접수 / 수납 / 서류 발급).
class HospitalHomeScreen extends StatelessWidget {
  const HospitalHomeScreen({super.key});

  /// 고른 업무로 들어간다. 무엇을 골랐는지 읽어 준다(음성 안내를 켰을 때).
  static void _open(
    BuildContext context,
    String title,
    HospitalService service, {
    bool reserved = false,
  }) {
    sayChoice(context, title);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HospitalIdentifyScreen(
          visit: HospitalVisit(service: service, hasReservation: reserved),
        ),
      ),
    );
  }

  /// 말로 고르기. "예약 확인", "진료 접수", "진료비 수납", "서류 발급".
  static Future<bool> _onVoice(BuildContext context, String heard) async {
    if (VoiceMatch.hasAny(heard, ['예약'])) {
      _open(context, '예약 확인', HospitalService.reception, reserved: true);
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['수납', '진료비', '결제', '계산'])) {
      _open(context, '진료비 수납', HospitalService.payment);
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['서류', '처방전', '발급', '출력'])) {
      _open(context, '서류 발급', HospitalService.certificate);
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['접수', '진료'])) {
      _open(context, '진료 접수', HospitalService.reception);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    Widget action(
      String title,
      String subtitle,
      IconData icon,
      HospitalService service, {
      bool reserved = false,
    }) {
      final reception = service == HospitalService.reception;
      final ink = reception ? const Color(0xff163e61) : const Color(0xff11594f);
      return Material(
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
          onTap: () => _open(context, title, service, reserved: reserved),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: ink, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: ink,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppTheme.body,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget section(String title, Widget first, Widget second) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.heading,
            ),
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth >=
                450 * MediaQuery.textScalerOf(context).scale(1)) {
              return Row(
                children: [
                  Expanded(child: first),
                  const SizedBox(width: 10),
                  Expanded(child: second),
                ],
              );
            }
            return Column(children: [first, const SizedBox(height: 6), second]);
          },
        ),
      ],
    );

    return KioskScaffold(
      title: '외래 무인창구',
      brand: '연습병원',
      brandIcon: Icons.local_hospital,
      guide: '연습할 업무를 선택해 주세요.',
      keepGuideEndingTogether: true,
      showMic: true,
      stepName: '외래 무인창구',
      onVoice: (heard) => _onVoice(context, heard),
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
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      '외래 무인창구',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            section(
              '진료 전',
              action(
                '예약 확인',
                '예약 내역 조회 · 도착 확인',
                Icons.event_available,
                HospitalService.reception,
                reserved: true,
              ),
              action(
                '진료 접수',
                '예약 없이 당일 접수',
                Icons.assignment_outlined,
                HospitalService.reception,
              ),
            ),
            const SizedBox(height: 16),
            section(
              '진료 후',
              action(
                '진료비 수납',
                '진료비 확인 · 카드 결제',
                Icons.credit_card,
                HospitalService.payment,
              ),
              action(
                '서류 발급',
                '처방전 출력',
                Icons.print_outlined,
                HospitalService.certificate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
