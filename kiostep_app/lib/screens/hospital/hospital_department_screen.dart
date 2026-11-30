import 'package:material_ui/material_ui.dart';

import '../../data/hospital_models.dart';
import '../../data/mock/mock_hospital_data.dart';
import '../../widgets/big_choice_button.dart';
import 'hospital_done_screen.dart';
import 'hospital_steps.dart';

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
    return HospitalStep(
      title: '진료과 선택',
      guide: '접수할 진료과를 골라 주세요.',
      step: 3,
      service: visit.service,
      bottom: ElevatedButton(
        onPressed: visit.department == null
            ? null
            : () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => HospitalDoneScreen(visit: visit),
                ),
              ),
        child: const Text('접수하기'),
      ),
      children: [
        for (final department in MockHospitalData.departments)
          BigChoiceButton(
            leading: department.emoji,
            label: department.name,
            subtitle: department.hint,
            selected: visit.department == department,
            onTap: () => setState(() => visit.department = department),
          ),
      ],
    );
  }
}
