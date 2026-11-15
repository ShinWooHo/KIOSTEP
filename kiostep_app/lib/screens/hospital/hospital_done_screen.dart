import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/practice_flow.dart';
import '../../data/hospital_models.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'hospital_home_screen.dart';

/// 병원 연습 마지막 단계: 업무별 완료 화면 (접수 번호표 / 수납 금액 / 서류 출력).
/// 실제 접수·결제·출력은 없습니다.
class HospitalDoneScreen extends StatelessWidget {
  const HospitalDoneScreen({super.key, required this.visit});

  final HospitalVisit visit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (String guide, String big, String detail) = switch (visit.service) {
      HospitalService.payment => (
          '진료비를 확인하고 결제해 주세요.',
          '12,300원',
          '카드를 투입구에 꽂아 주세요.\n(연습이라 실제로 결제되지 않아요)'
        ),
      HospitalService.certificate => (
          '서류를 뽑고 있어요.',
          '처방전 1장',
          '아래 출력구에서 종이를 가져가세요.'
        ),
      _ => (
          '접수가 끝났어요.',
          '${visit.ticketNumber ?? 23}번',
          '${visit.department?.name ?? '진료과'} 앞에서 기다려 주세요.\n'
              '앞에 ${visit.department?.waiting ?? 0}명이 기다리고 있어요.'
        ),
    };
    return KioskScaffold(
      title: visit.service?.label ?? '완료',
      guide: guide,
      step: HospitalHomeScreen.totalSteps,
      totalSteps: HospitalHomeScreen.totalSteps,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, size: 96, color: Colors.green),
              const SizedBox(height: 16),
              Text(big,
                  style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 56, color: AppTheme.primary)),
              const SizedBox(height: 16),
              Text(detail,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge),
            ],
          ),
        ),
      ),
      bottom: ElevatedButton(
        onPressed: () => exitPracticeFlow(Navigator.of(context)),
        child: const Text('끝내기'),
      ),
    );
  }
}
