import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/app_theme.dart';
import '../core/voice_service.dart';
import '../data/mission_models.dart';
import '../data/mission_tracker.dart';
import 'ad_banner.dart';
import 'notebook_sheet.dart';
import 'korean_guide_text.dart';
import '../screens/common/settings_screen.dart';

/// 모든 화면이 공통으로 쓰는 틀.
/// - 상단: 제목, 음성 안내 다시 듣기, 설정(글씨 크기)
/// - 본문 위: 안내 문구(guide) — 화면이 열리면 음성으로 읽어 줌
/// - 하단: 음성 인식(마이크) 자리
class KioskScaffold extends StatefulWidget {
  const KioskScaffold({
    super.key,
    required this.title,
    required this.guide,
    required this.body,
    this.step,
    this.totalSteps,
    this.bottom,
    this.showMic = false,
    this.showAd = false,
    this.showGuide = true,
    this.brand,
    this.brandIcon = Icons.local_cafe,
    this.stepLabels,
    this.onVoice,
    this.trailing,
    this.stepName,
    this.keepGuideEndingTogether = false,
    this.notebook = false,
  });

  final String title;

  /// 화면 위에 크게 보여 주고 음성으로 읽어 줄 안내 문구.
  final String guide;
  /// 본문에 별도 안내가 있는 화면은 공통 안내 띠만 생략한다.
  final bool showGuide;
  final bool keepGuideEndingTogether;
  /// 안내문과 본문을 함께 스크롤하는 노트 카드로 표시한다.
  final bool notebook;
  final Widget body;

  /// 단계 표시(예: 1/4). null이면 숨김.
  final int? step;
  final int? totalSteps;

  /// 하단 고정 버튼 영역(다음, 이전 등).
  final Widget? bottom;

  /// 음성 인식 버튼 표시 여부.
  final bool showMic;

  /// 하단 임시 광고 배너 표시 여부 (메뉴 성격의 화면에만 사용).
  final bool showAd;

  /// 매장 이름. 값을 주면 '실제 키오스크' 모양(매장 간판, 단계 줄, 도우미 줄,
  /// 아래 주문 판)으로 그린다. 지금은 카페 화면만 쓴다.
  final String? brand;

  /// [brand] 옆에 붙는 그림(카페는 컵, 기차는 기차)
  final IconData brandIcon;

  /// [brand] 모양일 때 위에 보여 줄 단계 이름들(예: 방법·메뉴·확인·결제).
  final List<String>? stepLabels;

  /// 음성 인식 결과를 화면에서 처리. 알아들었으면 true를 돌려주세요.
  final Future<bool> Function(String heard)? onVoice;

  /// 맨 위 줄 오른쪽, 버튼들 앞에 두는 작은 위젯(예: 가진 크레딧).
  final Widget? trailing;

  /// 미션 기록에 남길 단계 이름. 없으면 [stepLabels]의 [step]번째 이름을 쓰고,
  /// 그것도 없으면 이 화면은 기록하지 않는다.
  final String? stepName;

  @override
  State<KioskScaffold> createState() => _KioskScaffoldState();
}

class _KioskScaffoldState extends State<KioskScaffold> {
  @override
  void initState() {
    super.initState();
    final name = _stepName;
    if (name != null) missionTracker.enter(this, name);
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakGuide());
  }

  /// 미션 기록에 쓸 이 화면의 단계 이름.
  String? get _stepName {
    if (widget.stepName != null) return widget.stepName;
    final labels = widget.stepLabels;
    final step = widget.step;
    if (labels == null || step == null || step < 1 || step > labels.length) {
      return null;
    }
    return labels[step - 1];
  }

  void _speakGuide() {
    if (!mounted) return;
    if (AppSettingsScope.of(context).voiceGuideEnabled) {
      voice.speak(widget.guide);
    }
  }

  Future<void> _listen() async {
    final partial = ValueNotifier<String>('');
    // 듣는 동안 큰 안내 창을 띄워 둡니다.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mic, size: 36, color: Colors.red),
            SizedBox(width: 12),
            Text('듣고 있어요', style: TextStyle(fontSize: 26)),
          ],
        ),
        content: ValueListenableBuilder<String>(
          valueListenable: partial,
          builder: (_, words, _) => Text(
            words.isEmpty ? '천천히 말씀해 주세요' : words,
            style: const TextStyle(fontSize: 24),
          ),
        ),
        actions: [
          TextButton(
            onPressed: voice.stopListening,
            child: const Text('그만 듣기', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
    final heard = await voice.listen(onPartial: (w) => partial.value = w);
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    partial.dispose();
    var handled = false;
    if (heard != null && widget.onVoice != null) {
      handled = await widget.onVoice!(heard);
    }
    missionTracker.voice(this, ok: handled);
    if (!mounted || handled) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          heard != null
              ? (widget.onVoice != null
              ? '"$heard" 라고 들었어요. 다시 말씀해 주세요.'
              : '"$heard" 라고 들었어요')
              : (voice.lastError ?? '다시 말씀해 주세요.'),
          style: const TextStyle(fontSize: 20),
        ),
      ),
    );
  }

  @override
  void dispose() {
    missionTracker.leave(this);
    voice.stopGuide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = widget.brand;
    final kiosk = brand != null;
    final hasStep = widget.step != null && widget.totalSteps != null;
    return Listener(
      onPointerDown: (_) => missionTracker.touch(this),
      child: Scaffold(
        backgroundColor: widget.notebook ? NotebookSheet.background : null,
        appBar: AppBar(
          title: kiosk
              ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.brandIcon, size: 28),
              const SizedBox(width: 8),
              Flexible(
                child: Text(brand, overflow: TextOverflow.ellipsis),
              ),
            ],
          )
              : Text(widget.title),
          actions: [
            ?widget.trailing,
            IconButton(
              tooltip: '안내 다시 듣기',
              iconSize: 32,
              icon: const Icon(Icons.volume_up),
              onPressed: _speakGuide,
            ),
            IconButton(
              tooltip: '글씨 크기 설정',
              iconSize: 32,
              icon: const Icon(Icons.text_fields),
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasStep && kiosk && widget.stepLabels != null)
                _StepTrack(labels: widget.stepLabels!, current: widget.step!)
              else if (hasStep)
                LinearProgressIndicator(
                  value: widget.step! / widget.totalSteps!,
                  minHeight: 8,
                ),
              if (kiosk)
                _CoachBar(
                  guide: widget.guide,
                  keepEndingTogether: widget.keepGuideEndingTogether,
                  onMic: widget.showMic ? _listen : null,
                )
              else if (!widget.notebook && widget.showGuide)
                Container(
                  color: AppTheme.accent.withValues(alpha: 0.18),
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTheme.pagePadding),
                  child: Row(
                    children: [
                      if (widget.step != null && widget.totalSteps != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Text(
                            '${widget.step}/${widget.totalSteps}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          widget.guide,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              const _MissionBanner(),
              Expanded(child: widget.notebook
                  ? NotebookSheet(heading: widget.guide, child: widget.body)
                  : widget.body),
              if (widget.showAd) const AdBanner(),
              if (kiosk && widget.bottom != null)
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                        offset: Offset(0, -2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: widget.bottom,
                ),
              if (!kiosk && (widget.bottom != null || widget.showMic))
                Padding(
                  padding: const EdgeInsets.all(AppTheme.pagePadding),
                  child: Row(
                    children: [
                      if (widget.showMic) ...[
                        SizedBox(
                          height: AppTheme.buttonHeight,
                          width: AppTheme.buttonHeight,
                          child: IconButton.filledTonal(
                            tooltip: '말로 하기',
                            iconSize: 36,
                            icon: const Icon(Icons.mic),
                            onPressed: _listen,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (widget.bottom != null)
                        Expanded(child: widget.bottom!),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 키오스크 모양일 때 맨 위에 붙는 단계 줄. 지나온 단계는 체크로 바뀐다.
class _StepTrack extends StatelessWidget {
  const _StepTrack({required this.labels, required this.current});

  final List<String> labels;

  /// 지금 단계(1부터).
  final int current;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final idle = Colors.grey.shade400;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: i < current ? primary : idle,
                ),
              ),
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < current ? primary : idle,
              ),
              child: i + 1 < current
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : Text(
                '${i + 1}',
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              labels[i],
              style: TextStyle(
                fontSize: 15,
                fontWeight: i + 1 == current
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: i + 1 == current ? primary : Colors.black54,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 키오스크 모양일 때의 안내 줄. 실제 기계에는 없는, 연습을 돕는 도우미 말이다.
class _CoachBar extends StatelessWidget {
  const _CoachBar({required this.guide, required this.keepEndingTogether, this.onMic});
  final bool keepEndingTogether;

  final String guide;
  final VoidCallback? onMic;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      color: primary.withValues(alpha: 0.08),
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          Icon(Icons.record_voice_over, color: primary, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: keepEndingTogether ? KoreanGuideText(
              guide,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ) : Text(
              guide,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          if (onMic != null)
            IconButton.filledTonal(
              tooltip: '말로 하기',
              iconSize: 28,
              icon: const Icon(Icons.mic),
              onPressed: onMic,
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

/// 미션 진행 중일 때 안내 문구 아래에 붙는 목표 배너. 채점은 결제할 때 한다.
class _MissionBanner extends StatelessWidget {
  const _MissionBanner();

  void _showHints(BuildContext context, Mission m) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('💡 힌트', style: TextStyle(fontSize: 26)),
        content: Text(
          m.hints.isEmpty ? '이 미션은 힌트가 없어요.' : m.hints.join('\n\n'),
          style: const TextStyle(fontSize: 22),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('알겠어요', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Mission?>(
      valueListenable: currentMission,
      builder: (context, m, _) {
        if (m == null) return const SizedBox.shrink();
        return Container(
          width: double.infinity,
          color: const Color(0xFFFFF1C2),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.pagePadding,
            vertical: 10,
          ),
          child: Row(
            children: [
              const Text('🎯', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '미션: ${m.goal}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              if (m.timeLimitSec != null)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _MissionCountdown(limitSec: m.timeLimitSec!),
                ),
              TextButton(
                onPressed: () => _showHints(context, m),
                child: const Text('힌트', style: TextStyle(fontSize: 20)),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 미션 남은 시간. 1초마다 줄어들고, 다 쓰면 '시간 초과'로 바뀐다.
class _MissionCountdown extends StatefulWidget {
  const _MissionCountdown({required this.limitSec});

  final int limitSec;

  @override
  State<_MissionCountdown> createState() => _MissionCountdownState();
}

class _MissionCountdownState extends State<_MissionCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.limitSec - missionElapsedSec;
    final style = Theme.of(context).textTheme.bodyLarge;
    if (left <= 0) {
      return Text(
        '⏱ 시간 초과',
        style: style?.copyWith(
          color: const Color(0xFF9C2B2B),
          fontWeight: FontWeight.bold,
        ),
      );
    }
    final sec = (left % 60).toString().padLeft(2, '0');
    return Text('⏱ ${left ~/ 60}:$sec', style: style);
  }
}
