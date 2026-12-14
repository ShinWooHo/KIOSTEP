import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/format.dart';
import '../../core/practice_flow.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/auth_repository.dart';
import '../../data/hospital_models.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/mission_tracker.dart';
import '../../widgets/credit_result_box.dart';
import '../../widgets/mission_result_box.dart';
import '../../widgets/korean_guide_text.dart';
import '../../widgets/practice_tone.dart';
import '../../data/mock/mock_hospital_data.dart';
import 'hospital_panel.dart';
import 'hospital_steps.dart';

/// 병원 연습 마지막 단계: 업무별 완료 화면 (접수 번호표 / 수납 금액 / 서류 출력).
/// 실제 접수·결제·출력은 없습니다.
class HospitalDoneScreen extends StatefulWidget {
  const HospitalDoneScreen({super.key, required this.visit});

  final HospitalVisit visit;

  @override
  State<HospitalDoneScreen> createState() => _HospitalDoneScreenState();
}

class _HospitalDoneScreenState extends State<HospitalDoneScreen> {
  final _mission = currentMission.value;
  late final MissionGrade? _grade;

  /// F-MS01 결과를 서버에 남기는 일. 크레딧이 걸린 오늘의 미션이면 서버가 한 일을
  /// 다시 확인해 크레딧을 주고(F-CR02), 그 답을 이 화면에 보여 준다. 미션 중이 아니면 null.
  Future<MissionCredit?>? _saved;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    final mission = _mission;
    // 로그인한 회원은 본인 확인에서 누른 생년월일이 가입할 때 적은 생년월일과 맞아야 한다.
    final grade = mission == null
        ? null
        : gradeHospitalMission(
            mission,
            widget.visit,
            missionElapsedSec,
            birthYear: AuthRepository.current?.birthYear,
            birth6: AuthRepository.current?.birth6,
          );
    _grade = grade;
    if (mission != null && grade != null) {
      // 완료 화면이 뜨자마자 남긴다. '끝내기'를 누르지 않고 나가도 기록이 남는다.
      _saved = MissionRepository().saveResult(
        mission: mission,
        grade: grade,
        hospitalVisit: widget.visit,
        steps: missionTracker.finish(wrongSteps: grade.wrongSteps),
      );
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    sayChoice(context, '끝내기');
    final route = ModalRoute.of(context);
    final saved = _saved;
    if (saved != null) {
      setState(() => _finishing = true);
      await saved;
    }
    if (mounted && route?.isCurrent == true) {
      exitPracticeFlow(Navigator.of(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.visit;
    final theme = Theme.of(context);
    final (title, guide, big, detail) = switch (visit.service) {
      HospitalService.payment => (
        '수납 완료',
        '출력구에서 영수증과 처방전을 받아 주세요.',
        '영수증 1장 · 처방전 1장',
        '아래 출력구에서 서류를 가져가세요.',
      ),
      HospitalService.certificate => (
        '발급 완료',
        '처방전을 받아 주세요.',
        '처방전 1장',
        '아래 출력구에서 종이를 가져가세요.',
      ),
      HospitalService.reception => (
        visit.hasReservation ? '도착 확인 완료' : '접수 완료',
        '번호표를 받고 진료과 앞에서 기다려 주세요.',
        '대기 번호 23번',
        '${visit.hasReservation ? MockHospitalData.clinicRoom : visit.department?.name ?? '진료과'} 앞에서 기다려 주세요.\n'
            '앞에 ${visit.department?.waiting ?? 0}명이 기다리고 있어요.',
      ),
    };
    return HospitalStep(
      title: title,
      guide: guide,
      step: visit.service.totalSteps,
      service: visit.service,
      layout: visit.layout,
      track: false,
      onVoice: (heard) async {
        if (!VoiceMatch.hasAny(heard, ['끝', '확인', '처음', '나가'])) return false;
        _finish();
        return true;
      },
      bottom: ElevatedButton(
        onPressed: _finishing ? null : _finish,
        child: const Text('끝내기'),
      ),
      children: [
        if (_grade case final grade?)
          MissionResultBox(
            grade: grade,
            okText: '미션에서 요청한 병원 업무를 마쳤어요.',
            failText: '다음 연습에서 아래 항목을 확인해 보세요.',
          ),
        if (_saved != null)
          FutureBuilder<MissionCredit?>(
            future: _saved,
            builder: (context, snapshot) {
              final result = snapshot.data;
              if (result == null || result == MissionCredit.none) {
                return const SizedBox.shrink();
              }
              return CreditResultBox(
                credit: result,
                amount: _mission?.credit ?? 0,
              );
            },
          ),
        Container(
          height: 12,
          decoration: BoxDecoration(
            color: HospitalTone.terminal,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        if (visit.service != HospitalService.reception) ...[
          Text(
            big,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(color: ToneColors.ink),
          ),
          HospitalChoices(
            minPairWidth:
                visit.layout != HospitalLayout.grouped &&
                    visit.service == HospitalService.payment
                ? 610
                : null,
            children: [
              if (visit.service == HospitalService.payment)
                _Paper(
                  title: '진료비 계산서·영수증',
                  rows: [
                    ('진료 구분', '내과 외래'),
                    (
                      '총 진료비',
                      won(
                        MockHospitalData.patientAmount +
                            MockHospitalData.insuranceAmount,
                      ),
                    ),
                    ('보험 부담금', won(MockHospitalData.insuranceAmount)),
                    ('본인 부담금', won(MockHospitalData.patientAmount)),
                    ('카드 납부액', won(MockHospitalData.patientAmount)),
                    ('미납액', won(0)),
                  ],
                  footer: '환자 보관용',
                ),
              const _Paper(
                title: '원외 처방전',
                rows: [('진료과', '내과'), ('환자', '연습 환자'), ('처방 항목', '연습용 의약품 1종')],
                footer: '약국 제출용 · 조제 효력 없음',
              ),
            ],
          ),
        ] else
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: HospitalTone.sheet,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: HospitalTone.reception(context).border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  HospitalTone.iconDot(
                    context,
                    Icons.receipt_long,
                    AppTheme.primary,
                    size: 72,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    big,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: ToneColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Divider(
                    height: 28,
                    color: HospitalTone.reception(context).border,
                  ),
                  KoreanGuideText(
                    detail,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: ToneColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Paper extends StatelessWidget {
  const _Paper({required this.title, required this.rows, required this.footer});

  final String title;
  final List<(String, String)> rows;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final date = DateTime.now();
    final today = '${date.year}년 ${date.month}월 ${date.day}일';
    // 실제 영수증처럼 각진 종이. 그림자 없이 얇은 테두리만.
    return Card(
      color: const Color(0xFFFDFDFD),
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xffd9d6c8)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '키오스텝 연습병원',
                  style: text.labelLarge?.copyWith(color: HospitalTone.teal),
                ),
                Text(
                  title,
                  style: text.headlineSmall?.copyWith(color: ToneColors.ink),
                ),
                Text(
                  '발행일  $today',
                  style: const TextStyle(color: ToneColors.mutedInk),
                ),
                const Divider(thickness: 2, color: Color(0xffd9d6c8)),
                Table(
                  columnWidths: const {
                    0: FlexColumnWidth(1),
                    1: FlexColumnWidth(1.3),
                  },
                  border: const TableBorder(
                    horizontalInside: BorderSide(color: Color(0xffdeded4)),
                  ),
                  children: [
                    for (final (label, value) in rows)
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(label),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(value, textAlign: TextAlign.end),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
            Column(
              children: [
                const Divider(),
                Text('연습용 · $footer', textAlign: TextAlign.center),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
