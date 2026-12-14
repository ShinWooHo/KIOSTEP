import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../core/practice_flow.dart';
import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../core/voice_service.dart';
import '../../data/models.dart';
import '../../data/train_kiosk_layout.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/practice_tone.dart';

/// 기차 키오스크 위 단계 줄에 쓰는 이름.
const List<String> trainStepLabels = ['도착역', '날짜', '종류', '인원', '열차', '결제'];

const Color _doneColor = Color(0xFF1E6B45);
const Color _mutedColor = ToneColors.mutedInk;

/// 기차 발매기 색(진한 파랑)은 그대로 두고, 카드 바탕·테두리만 옅게 푼 톤.
ToneColors trainTone(BuildContext context) =>
    PracticePalette.of(context).brand(Theme.of(context).colorScheme.primary);

/// 고를 수 없는 단추·칸의 바탕, 테두리, 글자색(따뜻한 회색).
const Color trainOffFill = Color(0xFFEEEEEE);
const Color trainOffLine = Color(0xFFE0DBD0);
const Color trainOffInk = Color(0xFF9A9A94);

/// 흰 종이 카드 바탕(종이색보다 살짝 밝게).
const Color trainCardFill = Color(0xFFFEFEFE);

/// 연습 방식 카드처럼 생긴 동그란 화살표 단추. [light]면 흰 바탕에 색 화살표.
class TrainArrowDot extends StatelessWidget {
  const TrainArrowDot({
    super.key,
    required this.color,
    this.icon = Icons.chevron_right,
    this.size = 26,
    this.light = false,
  });

  final Color color;
  final IconData icon;
  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: light ? Colors.white : color,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, size: size * .75, color: light ? color : Colors.white),
  );
}
const List<String> _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 화면에 쓰는 짧은 날짜. 예) "11/26 (목)"
String shortDate(DateTime d) =>
    '${d.month}/${d.day} (${_weekdays[d.weekday - 1]})';

/// 읽어 줄 때 쓰는 날짜. 예) "11월 26일 목요일"
String spokenDate(DateTime d) =>
    '${d.month}월 ${d.day}일 ${_weekdays[d.weekday - 1]}요일';


/// 화면에 크게 쓰는 날짜. 예) "11월 26일 (목)"
String dateText(DateTime d) =>
    '${d.month}월 ${d.day}일 (${_weekdays[d.weekday - 1]})';


/// 걸리는 시간 글자. 예) "2시간 40분", "3시간", "50분"
String durationText(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m분';
  return m == 0 ? '$h시간' : '$h시간 $m분';
}


/// 자리(연습용). 열차 번호로 정해서 결제 화면과 승차권에 같게 나온다.
/// 예) "5호차 9A, 9B"
String seatText(TrainBookingDraft d) {
  final n = int.tryParse(d.train?.number ?? '') ?? 0;
  final car = d.seatClass == SeatClass.special ? 3 + n % 2 : 5 + n % 8;
  final row = 1 + n % 15;
  const cols = ['A', 'B', 'C', 'D'];
  final seats = [
    for (var i = 0; i < d.totalPeople; i++) '${row + i ~/ 4}${cols[i % 4]}',
  ];
  return '$car호차 ${seats.join(', ')}';
}

/// 지금 단계([step]) 앞까지 고른 내용 한 줄.
/// 예) "서울 → 부산 · 11/26 (목) · 빠른 열차 · 경로 1명"
String trainSummary(TrainBookingDraft d, int step) {
  final from = d.departure?.name ?? '';
  if (step <= 1) return '출발: $from역 (지금 계신 곳)';
  final parts = <String>['$from → ${d.arrival?.name ?? ''}'];
  if (step > 2 && d.date != null) parts.add(shortDate(d.date!));
  if (step > 3 && d.kind != null) parts.add(d.kind!.label);
  if (step > 4) parts.add(d.peopleText);
  if (step > 5 && d.train != null) {
    parts.add('${d.train!.label} ${d.seatClass.label}');
  }
  return parts.join(' · ');
}

/// "다음 쪽", "이전 역" 같은 말을 쪽 번호로 바꾼다. 해당 없으면 null.
int? pageFromVoice(String heard, int page, int pageCount) {
  if (VoiceMatch.hasAny(heard, ['다음쪽', '다음장', '넘겨', '다음역', '다음열차'])) {
    return page < pageCount - 1 ? page + 1 : page;
  }
  if (VoiceMatch.hasAny(heard, ['이전쪽', '앞쪽', '앞장', '이전역', '이전열차'])) {
    return page > 0 ? page - 1 : page;
  }
  return null;
}

/// "처음으로"를 누르는 동안에는 '이전 화면' 안내를 읽지 않게 막는다.
bool _leaving = false;

/// "처음으로": 기차 연습을 끝내고 시작했던 화면으로 돌아간다.
void leaveTrainKiosk(BuildContext context) {
  sayChoice(context, '처음으로');
  _leaving = true;
  exitPracticeFlow(Navigator.of(context));
  WidgetsBinding.instance.addPostFrameCallback((_) => _leaving = false);
}

/// 예약한 승차권을 뽑은 뒤 기차 첫 화면("승차권 사기 / 예약한 승차권 찾기")으로 돌아간다.
/// 승차권 화면과 그 아래 예약번호 화면, 두 화면을 닫는다.
void backToTrainStart(BuildContext context) {
  sayChoice(context, '', sentence: '첫 화면으로 돌아가요. 미션은 승차권 사기로 해요.');
  _leaving = true;
  Navigator.of(context)
    ..pop()
    ..pop();
  WidgetsBinding.instance.addPostFrameCallback((_) => _leaving = false);
}

/// 기차 키오스크 화면 공통 틀.
/// 위: 단계 줄, 고른 내용 줄 / 가운데: [body] / 아래: [bottom].
/// [layout]이 고른 내용 줄을 아래로 두면 [body]와 [bottom] 사이에 놓는다.
/// 마이크로 "처음으로", "이전", "확인"도 알아듣는다.
class TrainKioskScaffold extends StatelessWidget {
  const TrainKioskScaffold({
    super.key,
    required this.guide,
    required this.body,
    this.step,
    this.summary,
    this.summaryDone = false,
    this.bottom,
    this.onVoice,
    this.onConfirm,
    this.canGoBack = true,
    this.backBlockedText = '결제가 끝나서 뒤로 갈 수 없어요',
    this.layout = TrainKioskLayout.standard,
  });

  /// 화면이 열리면 읽어 주는 안내.
  final String guide;
  final Widget body;

  /// 단계 줄의 지금 단계(1~6, 모두 끝나면 7). null이면 단계 줄을 숨긴다.
  final int? step;

  /// 고른 내용 줄. null이면 숨긴다.
  final String? summary;

  /// 결제가 끝나서 고른 내용 줄을 초록색으로 보일지.
  final bool summaryDone;
  final Widget? bottom;

  /// 화면마다 알아듣는 말. 알아들었으면 true.
  final Future<bool> Function(String heard)? onVoice;

  /// "확인", "다음"이라고 말했을 때 할 일(확인 버튼과 같게).
  final VoidCallback? onConfirm;

  /// 결제가 끝난 화면처럼 뒤로 가면 안 되는 곳은 false.
  final bool canGoBack;

  /// 뒤로 갈 수 없는 화면에서 뒤로 가려 할 때 읽어 주는 말.
  final String backBlockedText;

  /// 이번 연습의 발매기 화면 구성.
  final TrainKioskLayout layout;

  Future<bool> _handleVoice(BuildContext context, String heard) async {
    if (onVoice != null && await onVoice!(heard)) return true;
    if (!context.mounted) return false;
    if (VoiceMatch.hasAny(heard, ['처음'])) {
      leaveTrainKiosk(context);
      return true;
    }
    if (canGoBack && VoiceMatch.hasAny(heard, ['뒤로', '이전'])) {
      Navigator.of(context).maybePop();
      return true;
    }
    if (onConfirm != null && VoiceMatch.hasAny(heard, ['확인', '다음', '결정'])) {
      sayChoice(context, '확인');
      onConfirm!();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final voiceOn = AppSettingsScope.of(context).voiceGuideEnabled;
    return PopScope(
      canPop: canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!voiceOn || _leaving) return;
        voice.speakTap(didPop ? '이전 화면으로 돌아가요' : backBlockedText);
      },
      child: KioskScaffold(
        title: '승차권 발매기',
        brand: '승차권 발매기',
        brandIcon: Icons.train,
        guide: guide,
        showMic: true,
        stepName: step != null && step! <= trainStepLabels.length
            ? trainStepLabels[step! - 1]
            : null,
        onVoice: (heard) => _handleVoice(context, heard),
        body: ColoredBox(
          color: ToneColors.paper,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (step != null) TrainStepBar(current: step!),
            if (summary != null && !layout.summaryBottom)
              TrainSummaryBar(text: summary!, done: summaryDone),
            Expanded(child: body),
            if (summary != null && layout.summaryBottom)
              TrainSummaryBar(text: summary!, done: summaryDone, atBottom: true),
          ],
        ),
        ),
        bottom: bottom,
      ),
    );
  }
}

/// 단계 줄. 지나온 단계는 체크, 지금 단계는 꽉 찬 동그라미, 남은 단계는 옅은 동그라미.
/// 연습을 돕는 줄이라 다른 키오스크의 단계 줄과 같은 세이지 톤으로 둔다.
class TrainStepBar extends StatelessWidget {
  const TrainStepBar({super.key, required this.current});

  /// 지금 단계(1~6). 7이면 모두 끝난 것.
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: current > trainStepLabels.length
          ? '모든 단계를 마쳤어요'
          : '${trainStepLabels.length}단계 중 $current단계, ${trainStepLabels[current - 1]}',
      excludeSemantics: true,
      child: Container(
        decoration: const BoxDecoration(
          color: ToneColors.paper,
          border: Border(bottom: BorderSide(color: NotebookPaper.rule)),
        ),
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
        child: Row(
          children: [
            for (var i = 0; i < trainStepLabels.length; i++)
              Expanded(child: _stepCell(context, i + 1)),
          ],
        ),
      ),
    );
  }

  Widget _stepCell(BuildContext context, int n) {
    final tone = PracticePalette.of(context).practice;
    final done = n < current;
    final now = n == current;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done || now ? tone.accent : tone.fill,
            border: Border.all(color: done || now ? tone.accent : tone.border),
          ),
          child: done
              ? const Icon(Icons.check, size: 18, color: Colors.white)
              : Text(
            '$n',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: now ? Colors.white : tone.accent,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          trainStepLabels[n - 1],
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: 14,
            fontWeight: now ? FontWeight.w800 : FontWeight.w500,
            color: now ? ToneColors.ink : _mutedColor,
          ),
        ),
      ],
    );
  }
}

/// 고른 내용 줄 + "처음으로" 버튼.
class TrainSummaryBar extends StatelessWidget {
  const TrainSummaryBar({
    super.key,
    required this.text,
    this.done = false,
    this.atBottom = false,
  });

  final String text;
  final bool done;

  /// 화면 아래(확인 버튼 위)에 놓였는지. 위쪽 경계선을 긋는다.
  final bool atBottom;

  @override
  Widget build(BuildContext context) {
    final tone = done
        ? PracticePalette.of(context).brand(_doneColor)
        : trainTone(context);
    final line = BorderSide(color: tone.border);
    return Container(
      decoration: BoxDecoration(
        color: tone.fill,
        border: atBottom ? Border(top: line) : Border(bottom: line),
      ),
      padding: const EdgeInsets.fromLTRB(16, 2, 4, 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: tone.accent),
            ),
          ),
          TextButton.icon(
            onPressed: () => leaveTrainKiosk(context),
            style: TextButton.styleFrom(foregroundColor: tone.accent),
            icon: const Icon(Icons.home, size: 24),
            label: const Text(
              '처음으로',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

/// 목록 아래 [이전 역] 1 / 3쪽 [다음 역]. 누를 때마다 몇 쪽인지 읽어 준다.
class TrainPager extends StatelessWidget {
  const TrainPager({
    super.key,
    required this.page,
    required this.pageCount,
    required this.unit,
    required this.onChanged,
  });

  /// 지금 쪽(0부터).
  final int page;
  final int pageCount;

  /// 버튼 이름에 붙는 말. 예) '역', '열차'
  final String unit;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final tone = trainTone(context);
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 52),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      backgroundColor: trainCardFill,
      foregroundColor: tone.accent,
      disabledBackgroundColor: trainOffFill,
      disabledForegroundColor: trainOffInk,
      side: BorderSide(color: tone.border, width: 1.2),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
    final hasPrev = page > 0;
    final hasNext = page < pageCount - 1;
    Widget dot(IconData icon, bool on) => TrainArrowDot(
      icon: icon,
      color: on ? tone.accent : trainOffLine,
      size: 26,
    );
    return Row(
      children: [
        OutlinedButton.icon(
          style: style,
          onPressed: hasPrev
              ? sayAnd(context, '이전 $unit', () => onChanged(page - 1),
              sentence: '이전 쪽으로 넘겼어요. $page쪽이에요.')
              : null,
          icon: dot(Icons.chevron_left, hasPrev),
          label: Text('이전 $unit'),
        ),
        Expanded(
          // 좁은 화면에서 두 줄로 넘어가 단추보다 키가 커지지 않게, 한 줄에 맞춰 줄인다.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${page + 1} / $pageCount쪽',
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ToneColors.ink,
                ),
              ),
            ),
          ),
        ),
        OutlinedButton.icon(
          style: style,
          onPressed: hasNext
              ? sayAnd(context, '다음 $unit', () => onChanged(page + 1),
              sentence: '다음 쪽으로 넘겼어요. ${page + 2}쪽이에요.')
              : null,
          icon: dot(Icons.chevron_right, hasNext),
          iconAlignment: IconAlignment.end,
          label: Text('다음 $unit'),
        ),
      ],
    );
  }
}

/// 아래 큰 확인 버튼. 아직 고르지 않았으면([onPressed]가 null) 회색으로 [waitingLabel].
class TrainConfirmButton extends StatelessWidget {
  const TrainConfirmButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.waitingLabel = '먼저 골라 주세요',
  });

  final String label;
  final VoidCallback? onPressed;
  final String waitingLabel;

  @override
  Widget build(BuildContext context) {
    final action = onPressed;
    return ElevatedButton(
      style: trainBottomButton(context),
      onPressed: action == null ? null : sayAnd(context, '확인', action),
      child: Text(action == null ? waitingLabel : label),
    );
  }
}

/// 아래 큰 단추 모양: 그림자 없이 둥글게, 바탕은 기차 파랑 그대로.
/// 아직 누를 수 없으면 옅은 파랑 바탕에 테두리.
ButtonStyle trainBottomButton(BuildContext context) {
  final tone = trainTone(context);
  return ElevatedButton.styleFrom(
    elevation: 0,
    shadowColor: Colors.transparent,
    disabledBackgroundColor: tone.fill,
    disabledForegroundColor: tone.accent.withValues(alpha: .6),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
  ).copyWith(
    side: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.disabled)
          ? BorderSide(color: tone.border, width: 1.2)
          : BorderSide.none,
    ),
  );
}


/// 말로 쪽을 넘겼을 때 읽어 준다. 더 넘길 쪽이 없으면 그렇게 말한다.
void sayPageTurn(BuildContext context, int from, int to) {
  final sentence = to == from
      ? '더 넘길 쪽이 없어요.'
      : '${to > from ? '다음' : '이전'} 쪽으로 넘겼어요. ${to + 1}쪽이에요.';
  sayChoice(context, '', sentence: sentence);
}

/// 고르는 버튼(역, 날짜, 인원 등). 고른 것은 파랑 바탕, 아니면 밝은 종이 바탕에 옅은 파랑 테두리.
/// 고를 수 없는 것([onPressed]가 null)은 따뜻한 회색.
/// [icon]을 주면 목록 모양(왼쪽 아이콘, 왼쪽 맞춘 글씨, 오른쪽 동그란 화살표)이 된다.
class TrainChoiceButton extends StatelessWidget {
  const TrainChoiceButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.height = 58,
    this.fontSize = 20,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;
  final double height;
  final double fontSize;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tone = trainTone(context);
    final primary = tone.accent;
    final enabled = onPressed != null;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: Size(0, height),
          padding: EdgeInsets.symmetric(horizontal: icon == null ? 4 : 10),
          backgroundColor: selected ? primary : trainCardFill,
          foregroundColor: selected ? Colors.white : primary,
          disabledBackgroundColor: trainOffFill,
          disabledForegroundColor: trainOffInk,
          side: BorderSide(
            color: !enabled
                ? trainOffLine
                : (selected ? primary : tone.border),
            width: selected ? 2.5 : 1.5,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
        ),
        onPressed: onPressed,
        child: icon == null
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1),
              )
            : Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? Colors.white.withValues(alpha: .2)
                          : tone.fill,
                      border: selected ? null : Border.all(color: tone.border),
                    ),
                    child: Icon(icon, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(label, maxLines: 1),
                    ),
                  ),
                  TrainArrowDot(
                    color: enabled ? primary : trainOffLine,
                    light: selected,
                  ),
                ],
              ),
      ),
    );
  }
}
