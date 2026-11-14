import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/responsive.dart';
import '../../data/hospital_models.dart';
import '../../data/mock/mock_hospital_data.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'hospital_done_screen.dart';
import 'hospital_home_screen.dart';

/// 병원 연습 3단계(접수만): 진료과 선택. 폰 2칸, 태블릿 3~4칸.
class HospitalDepartmentScreen extends StatefulWidget {
  const HospitalDepartmentScreen({super.key, required this.visit});

  final HospitalVisit visit;

  @override
  State<HospitalDepartmentScreen> createState() =>
      _HospitalDepartmentScreenState();
}

class _HospitalDepartmentScreenState extends State<HospitalDepartmentScreen> {
  @override
  Widget build(BuildContext context) {
    final visit = widget.visit;
    final theme = Theme.of(context);
    return KioskScaffold(
      title: '진료과 선택',
      guide: '어느 진료과로 가시나요?',
      step: 3,
      totalSteps: HospitalHomeScreen.totalSteps,
      showMic: true,
      body: GridView.count(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        crossAxisCount: context.gridColumns(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: context.isTablet ? 1.3 : 0.9,
        children: [
          for (final d in MockHospitalData.departments)
            _DeptCard(
              dept: d,
              selected: visit.department?.id == d.id,
              onTap: () => setState(() => visit.department = d),
              theme: theme,
            ),
        ],
      ),
      bottom: ElevatedButton(
        onPressed: visit.department == null
            ? null
            : () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => HospitalDoneScreen(visit: visit),
                )),
        child: Text(visit.department == null
            ? '진료과를 골라 주세요'
            : '${visit.department!.name} 접수하기'),
      ),
    );
  }
}

class _DeptCard extends StatelessWidget {
  const _DeptCard({
    required this.dept,
    required this.selected,
    required this.onTap,
    required this.theme,
  });

  final Department dept;
  final bool selected;
  final VoidCallback onTap;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppTheme.primary;
    return Material(
      color: selected ? AppTheme.primary : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.primary, width: 2),
          ),
          // 글씨를 크게 설정해도 칸 밖으로 넘치지 않게 필요하면 살짝 줄입니다.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(dept.emoji, style: const TextStyle(fontSize: 44)),
                const SizedBox(height: 6),
                Text(dept.name,
                    style: theme.textTheme.titleLarge?.copyWith(color: fg)),
                if (dept.hint != null)
                  Text(dept.hint!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: fg)),
                const SizedBox(height: 4),
                Text('대기 ${dept.waiting}명',
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: fg, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
