import 'package:material_ui/material_ui.dart';

import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/hospital_models.dart';
import '../../data/mission_tracker.dart';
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
  void _pick(Department department) {
    sayChoice(context, department.name);
    // 고른 진료과를 다른 과로 바꾸면 실수로 센다.
    final before = widget.visit.department;
    if (before != null && before.id != department.id) missionTracker.mistake();
    setState(() => widget.visit.department = department);
  }

  void _submit() {
    sayChoice(context, '접수하기');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => HospitalDoneScreen(visit: widget.visit),
      ),
    );
  }

  /// 말로 고르기. 진료과 이름을 말하면 고르고, "접수"나 "확인"이면 접수한다.
  Future<bool> _onVoice(String heard) async {
    const departments = MockHospitalData.departments;
    final i = VoiceMatch.bestName(heard, [for (final d in departments) d.name]);
    if (i >= 0) {
      _pick(departments[i]);
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['접수', '확인', '다음'])) {
      if (widget.visit.department == null) {
        sayChoice(context, '', sentence: '먼저 진료과를 골라 주세요.');
      } else {
        _submit();
      }
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.visit;
    return HospitalStep(
      title: '진료과 선택',
      guide: '접수할 진료과를 골라 주세요.',
      step: 3,
      service: visit.service,
      onVoice: _onVoice,
      bottom: ElevatedButton(
        onPressed: visit.department == null ? null : _submit,
        child: const Text('접수하기'),
      ),
      children: [
        for (final department in MockHospitalData.departments)
          BigChoiceButton(
            leading: department.emoji,
            label: department.name,
            subtitle: department.hint,
            selected: visit.department == department,
            onTap: () => _pick(department),
          ),
      ],
    );
  }
}
