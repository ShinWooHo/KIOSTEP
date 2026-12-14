import 'package:material_ui/material_ui.dart';

import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/hospital_models.dart';
import '../../data/mission_tracker.dart';
import '../../data/mock/mock_hospital_data.dart';
import '../../widgets/big_choice_button.dart';
import '../../widgets/practice_tone.dart';
import 'hospital_done_screen.dart';
import 'hospital_steps.dart';
import 'hospital_panel.dart';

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
      layout: visit.layout,
      onVoice: _onVoice,
      bottom: ElevatedButton(
        onPressed: visit.department == null ? null : _submit,
        child: const Text('접수하기'),
      ),
      children: [
        HospitalChoices(
          minPairWidth: visit.layout == HospitalLayout.tiles ? 320 : null,
          children: [
            for (final department in MockHospitalData.departments)
              if (visit.layout == HospitalLayout.grouped)
                BigChoiceButton(
                  leading: department.emoji,
                  label: department.name,
                  subtitle: department.hint,
                  selected: visit.department == department,
                  onTap: () => _pick(department),
                )
              else
                _DepartmentChoice(
                  department: department,
                  selected: visit.department == department,
                  tile: visit.layout == HospitalLayout.tiles,
                  onTap: () => _pick(department),
                ),
          ],
        ),
      ],
    );
  }
}

class _DepartmentChoice extends StatelessWidget {
  const _DepartmentChoice({
    required this.department,
    required this.selected,
    required this.tile,
    required this.onTap,
  });
  final Department department;
  final bool selected, tile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final tone = PracticePalette.of(context).brand(primary);
    final name = Text(
      department.name,
      textAlign: tile ? TextAlign.center : TextAlign.start,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: selected ? primary : ToneColors.ink,
      ),
    );
    final hint = department.hint;
    final description = Column(
      crossAxisAlignment: tile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        name,
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text(
            hint,
            textAlign: tile ? TextAlign.center : TextAlign.start,
            style: const TextStyle(color: ToneColors.mutedInk),
          ),
        ],
      ],
    );
    // 이모지는 옅은 동그라미 안에.
    final icon = Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HospitalTone.sheet,
        shape: BoxShape.circle,
        border: Border.all(color: tone.border),
      ),
      child: Text(department.emoji, style: const TextStyle(fontSize: 26)),
    );
    final selection = selected
        ? ToneDot(icon: Icons.check_rounded, color: primary, size: 26)
        : Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: HospitalTone.sheet,
              border: Border.all(color: tone.border, width: 2),
            ),
          );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: HospitalTone.tint(primary, selected ? .16 : .06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? primary : tone.border,
            width: selected ? 2.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: tile
                ? Column(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Center(child: icon),
                          Positioned(
                            top: 0,
                            bottom: 0,
                            right: 0,
                            child: Center(child: selection),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      description,
                    ],
                  )
                : Row(
                    children: [
                      icon,
                      const SizedBox(width: 14),
                      Expanded(child: description),
                      const SizedBox(width: 8),
                      selection,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
