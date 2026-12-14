import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/auth_repository.dart';
import '../../data/hospital_models.dart';
import '../../data/mission_models.dart';
import '../../data/mission_tracker.dart';
import '../../widgets/number_pad.dart';
import '../../widgets/korean_guide_text.dart';
import '../../widgets/practice_tone.dart';
import 'hospital_department_screen.dart';
import 'hospital_steps.dart';
import 'hospital_panel.dart';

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

  /// 가입할 때 적은 출생연도. 미션 중인 회원에게만 본다(연습과 둘러보기는 아무 숫자나 된다).
  /// 이 해로 시작하는 생년월일을 눌러야 병원 미션을 해낸 것으로 본다.
  final int? _birthYear = currentMission.value == null
      ? null
      : AuthRepository.current?.birthYear;

  String get _yy => ((_birthYear ?? 0) % 100).toString().padLeft(2, '0');

  /// 가입할 때 적은 생년월일 6자리. 있으면 이 숫자를 그대로 눌러야 미션이 인정된다.
  final String? _birth6 = currentMission.value == null
      ? null
      : AuthRepository.current?.birth6;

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
    // 누른 번호를 지우면 잘못 누른 것이라 실수로 센다.
    if (v.phoneTail.isNotEmpty || v.birth.isNotEmpty) missionTracker.mistake();
    if (v.phoneTail.isNotEmpty) {
      v.phoneTail = v.phoneTail.substring(0, v.phoneTail.length - 1);
    } else if (v.birth.isNotEmpty) {
      v.birth = v.birth.substring(0, v.birth.length - 1);
    }
  });

  void _clear() => setState(() {
    final v = widget.visit;
    if (v.phoneTail.isNotEmpty || v.birth.isNotEmpty) missionTracker.mistake();
    widget.visit
      ..birth = ''
      ..phoneTail = '';
  });

  /// 말로 누르기. 번호를 부르면 그대로 눌리고, "지워", "전부 지워", "확인"도 알아듣는다.
  Future<bool> _onVoice(String heard) async {
    if (VoiceMatch.hasAny(heard, ['전부', '전체', '모두지', '다시'])) {
      sayChoice(context, '', sentence: '모두 지웠어요.');
      _clear();
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['지워', '지움', '지우'])) {
      sayChoice(context, '', sentence: '하나 지웠어요.');
      _backspace();
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['확인', '다음'])) {
      if (!_done) {
        sayChoice(context, '', sentence: '숫자를 끝까지 눌러 주세요.');
        return true;
      }
      _next();
      return true;
    }
    final digits = VoiceMatch.digits(heard);
    if (digits.isEmpty) return false;
    for (final d in digits.split('')) {
      _digit(d);
    }
    sayChoice(
      context,
      '',
      sentence: _done
          ? '다 눌렀어요. 환자 확인을 눌러 주세요.'
          : (_onPhone ? '이제 휴대폰 번호 뒤 네 자리를 눌러 주세요.' : '$digits 눌렀어요.'),
    );
    return true;
  }

  void _next() {
    sayChoice(context, '환자 확인');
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
      layout: widget.visit.layout,
    );
    final pad = NumberPad(
      onDigit: (d) {
        sayChoice(context, '', sentence: d);
        _digit(d);
      },
      onBackspace: _backspace,
      onClear: _clear,
    );
    final mine = _birthYear != null;

    return HospitalStep(
      title: '환자 확인',
      guide: _onPhone
          ? '휴대폰 번호 뒤 4자리를 눌러 주세요.'
          : mine
          ? '내 생년월일 6자리를 눌러 주세요.'
          : '연습 환자의 생년월일 6자리를 눌러 주세요.',
      step: 2,
      service: widget.visit.service,
      layout: widget.visit.layout,
      onVoice: _onVoice,
      bottom: ElevatedButton(
        onPressed: _done ? _next : null,
        child: const Text('환자 확인'),
      ),
      children: [
        KoreanGuideText(
          // 미션 중인 회원은 가입할 때 적은 출생연도와 맞아야 미션이 인정된다.
          _birth6 != null
              ? '가입할 때 적은 주민등록번호 앞자리(생년월일 6자리)를 눌러야 미션이 인정돼요.'
              : mine
              ? '가입할 때 적은 $_birthYear년생에 맞게 $_yy로 시작하는 생년월일을 눌러야 미션이 인정돼요.'
              : '연습할 숫자를 자유롭게 입력하세요.',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: ToneColors.ink),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(20) / 20;
            if (widget.visit.layout != HospitalLayout.tiles &&
                constraints.maxWidth >= 540 * scale) {
              final padFirst = widget.visit.layout == HospitalLayout.desks;
              return Row(
                children: [
                  Expanded(child: padFirst ? pad : inputs),
                  const SizedBox(width: 20),
                  Expanded(child: padFirst ? inputs : pad),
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
    required this.layout,
  });

  final String birth;
  final String phoneTail;
  final bool focusPhone;
  final HospitalLayout layout;

  @override
  Widget build(BuildContext context) {
    return HospitalChoices(
      minPairWidth: layout == HospitalLayout.tiles ? 405 : null,
      gap: 16,
      children: [
        _Box(label: '생년월일', value: birth, length: 6, active: !focusPhone),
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
    final tone = PracticePalette.of(context).brand(AppTheme.primary);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active ? HospitalTone.tint(tone.accent, .06) : HospitalTone.sheet,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? tone.accent : tone.border,
          width: active ? 2.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.titleLarge?.copyWith(
                color: active ? tone.accent : ToneColors.mutedInk,
              ),
            ),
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
                                : i < value.length
                                ? tone.accent
                                : tone.border,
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
                            color: ToneColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
