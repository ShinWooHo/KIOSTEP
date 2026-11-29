import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/hospital_models.dart';
import '../../widgets/number_pad.dart';
import '../../widgets/korean_guide_text.dart';
import 'hospital_department_screen.dart';
import 'hospital_steps.dart';

/// 병원 연습 2단계: 본인 확인 (생년월일 6자리 → 휴대폰 뒷자리 4자리).
class HospitalIdentifyScreen extends StatefulWidget {
  const HospitalIdentifyScreen({super.key, required this.visit});

  final HospitalVisit visit;

  @override
  State<HospitalIdentifyScreen> createState() => _HospitalIdentifyScreenState();
}

class _HospitalIdentifyScreenState extends State<HospitalIdentifyScreen> {
  bool get _onPhone => widget.visit.birth.length == 6;
  bool get _done => _onPhone && widget.visit.phoneTail.length == 4;

  void _digit(String d) => setState(() {
    final v = widget.visit;
    if (!_onPhone) {
      v.birth += d;
    } else if (v.phoneTail.length < 4) {
      v.phoneTail += d;
    }
  });

  void _backspace() => setState(() {
    final v = widget.visit;
    if (v.phoneTail.isNotEmpty) {
      v.phoneTail = v.phoneTail.substring(0, v.phoneTail.length - 1);
    } else if (v.birth.isNotEmpty) {
      v.birth = v.birth.substring(0, v.birth.length - 1);
    }
  });

  void _clear() => setState(() {
    widget.visit
      ..birth = ''
      ..phoneTail = '';
  });

  void _next() {
    final v = widget.visit;
    final Widget next =
        v.service == HospitalService.reception && !v.hasReservation
        ? HospitalDepartmentScreen(visit: v)
        : HospitalConfirmScreen(visit: v);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) {
    final inputs = _Inputs(
      birth: widget.visit.birth,
      phoneTail: widget.visit.phoneTail,
      focusPhone: _onPhone,
    );
    final pad = NumberPad(
      onDigit: _digit,
      onBackspace: _backspace,
      onClear: _clear,
    );

    return HospitalStep(
      title: '환자 확인',
      guide: _onPhone ? '휴대폰 번호 뒤 4자리를 눌러 주세요.' : '연습 환자의 생년월일 6자리를 눌러 주세요.',
      step: 2,
      service: widget.visit.service,
      bottom: ElevatedButton(
        onPressed: _done ? _next : null,
        child: const Text('환자 확인'),
      ),
      children: [
        KoreanGuideText(
          '연습할 숫자를 자유롭게 입력하세요.',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(20) / 20;
            if (constraints.maxWidth >= 540 * scale) {
              return Row(
                children: [
                  Expanded(child: inputs),
                  const SizedBox(width: 20),
                  Expanded(child: pad),
                ],
              );
            }
            return Column(children: [inputs, const SizedBox(height: 12), pad]);
          },
        ),
      ],
    );
  }
}

class _Inputs extends StatelessWidget {
  const _Inputs({
    required this.birth,
    required this.phoneTail,
    required this.focusPhone,
  });

  final String birth;
  final String phoneTail;
  final bool focusPhone;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Box(label: '생년월일', value: birth, length: 6, active: !focusPhone),
        const SizedBox(height: 16),
        _Box(
          label: '휴대폰 뒷자리',
          value: phoneTail,
          length: 4,
          active: focusPhone,
          masked: true,
        ),
      ],
    );
  }
}

/// 자리수만큼 칸을 그려서 몇 개 눌렀는지 한눈에 보이게 합니다.
class _Box extends StatelessWidget {
  const _Box({
    required this.label,
    required this.value,
    required this.length,
    required this.active,
    this.masked = false,
  });

  final String label;
  final String value;
  final int length;
  final bool active;
  final bool masked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? AppTheme.primary : Colors.grey.shade400,
          width: active ? 3 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < length; i++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: i == value.length && active
                              ? AppTheme.accent
                              : Colors.grey,
                          width: 3,
                        ),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        i < value.length ? (masked ? '●' : value[i]) : '',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
