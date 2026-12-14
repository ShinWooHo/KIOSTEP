import 'package:material_ui/material_ui.dart';

import '../../data/mission_tracker.dart';
import '../../widgets/number_pad.dart';
import '../../widgets/practice_tone.dart';
import 'cafe_widgets.dart';

/// 결제 직전에 뜨는 포인트 적립 창. 실제 매장에서 자주 막히는 단계라 연습에 넣었다.
/// 적립하거나 건너뛰면 true(결제로 진행), 창을 닫으면 false.
/// 입력한 번호는 어디에도 저장하거나 보내지 않는다.
Future<bool> showCafePointsDialog(
  BuildContext context, {
  ThemeData? theme,
}) async {
  final proceed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) {
      const dialog = _PointsDialog();
      return theme == null ? dialog : Theme(data: theme, child: dialog);
    },
  );
  return proceed ?? false;
}

class _PointsDialog extends StatefulWidget {
  const _PointsDialog();

  @override
  State<_PointsDialog> createState() => _PointsDialogState();
}

class _PointsDialogState extends State<_PointsDialog> {
  /// 010 뒤에 누르는 8자리.
  static const _length = 8;

  bool _entering = false;
  String _digits = '';

  /// 예: 010-1234-56__
  String get _shown {
    final padded = _digits.padRight(_length, '_');
    return '010-${padded.substring(0, 4)}-${padded.substring(4)}';
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final tone = cafeTone(context);
    final soft = cafeSoftOutlinedStyle(context);
    final filled = cafeFilledStyle();
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: ToneColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: tone.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SizedBox(width: 4),
                  ToneDot(icon: Icons.card_giftcard, color: primary, size: 38),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      '포인트 적립',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: ToneColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '닫기',
                    iconSize: 32,
                    color: ToneColors.mutedInk,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!_entering) ...[
                const Text(
                  '포인트를 적립하시겠어요?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, color: ToneColors.ink),
                ),
                const SizedBox(height: 6),
                const Text(
                  '적립하지 않아도 주문할 수 있어요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: ToneColors.mutedInk),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: filled,
                  onPressed: () {
                    sayTap(context, '전화번호로 적립');
                    setState(() => _entering = true);
                  },
                  child: const Text('전화번호로 적립'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  style: soft,
                  onPressed: () {
                    sayTap(context, '적립 안 함');
                    Navigator.of(context).pop(true);
                  },
                  child: const Text('적립 안 함'),
                ),
              ] else ...[
                const Text(
                  '휴대폰 번호를 눌러 주세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, color: ToneColors.ink),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: primary, width: 2),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _shown,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        color: ToneColors.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                NumberPad(
                  onDigit: (d) {
                    sayTap(context, d);
                    if (_digits.length < _length) setState(() => _digits += d);
                  },
                  onBackspace: () {
                    sayTap(context, '지움');
                    if (_digits.isNotEmpty) {
                      // 누른 번호를 지우면 잘못 누른 것이라 실수로 센다.
                      missionTracker.mistake();
                      setState(
                        () =>
                            _digits = _digits.substring(0, _digits.length - 1),
                      );
                    }
                  },
                  onClear: () {
                    sayTap(context, '전체 지움');
                    if (_digits.isNotEmpty) missionTracker.mistake();
                    setState(() => _digits = '');
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: soft,
                        onPressed: () {
                          sayTap(context, '적립 안 함');
                          Navigator.of(context).pop(true);
                        },
                        child: const Text('적립 안 함'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: filled,
                        onPressed: _digits.length == _length
                            ? () {
                                sayTap(context, '적립하기');
                                Navigator.of(context).pop(true);
                              }
                            : null,
                        child: const Text('적립하기'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
