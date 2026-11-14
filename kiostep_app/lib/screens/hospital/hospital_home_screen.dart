import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/responsive.dart';
import '../../data/hospital_models.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'hospital_identify_screen.dart';

/// 병원 연습 1단계: 업무 선택 (접수 / 수납 / 서류 발급).
/// 태블릿에서는 큰 카드 3개를 가로로 놓습니다.
class HospitalHomeScreen extends StatelessWidget {
  const HospitalHomeScreen({super.key});

  static const int totalSteps = 4;

  void _start(BuildContext context, HospitalService s) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => HospitalIdentifyScreen(visit: HospitalVisit()..service = s),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '병원 무인 접수기',
      guide: '어떤 일로 오셨나요?',
      step: 1,
      totalSteps: totalSteps,
      showMic: true,
      body: context.isTablet ? _tablet(context) : _phone(context),
    );
  }

  Widget _phone(BuildContext context) => ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          for (final s in HospitalService.values) ...[
            BigChoiceButton(
              leading: s.emoji,
              label: s.label,
              subtitle: s.description,
              onTap: () => _start(context, s),
            ),
            const SizedBox(height: 16),
          ],
        ],
      );

  Widget _tablet(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Row(
        children: [
          for (final s in HospitalService.values) ...[
            Expanded(
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => _start(context, s),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppTheme.primary, width: 3),
                    ),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(s.emoji, style: const TextStyle(fontSize: 96)),
                        const SizedBox(height: 16),
                        Text(s.label,
                            style: theme.textTheme.headlineMedium
                                ?.copyWith(fontSize: 36, color: AppTheme.primary)),
                        const SizedBox(height: 8),
                        Text(s.description,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (s != HospitalService.values.last) const SizedBox(width: 24),
          ],
        ],
      ),
    );
  }
}
