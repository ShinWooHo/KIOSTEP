import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/widgets/kiosk_scaffold.dart' as classic;

import '../core/app_settings.dart';
import '../core/app_theme.dart';
import '../core/voice_service.dart';
import '../data/mission_models.dart';
import '../data/mission_tracker.dart';
import 'ad_banner.dart';
import 'notebook_sheet.dart';
import 'korean_guide_text.dart';
import 'notebook_paper.dart';
import 'practice_tone.dart';
import '../screens/common/settings_screen.dart';

/// 모든 화면이 공통으로 쓰는 틀.
/// - 상단: 제목, 음성 안내 켜기·끄기, 환경설정(톱니바퀴)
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
    this.wrapTitle = false,
    this.brand,
    this.brandIcon = Icons.local_cafe,
    this.brandLogo,
    this.stepLabels,
    this.onVoice,
    this.trailing,
    this.leading,
    this.drawer,
    this.stepName,
    this.keepGuideEndingTogether = false,
    this.notebook = false,
    this.notebookPlain = false,
  });

  final String title;

  /// 일반 앱의 긴 제목을 글씨 확대 시 두 줄로 표시한다.
  final bool wrapTitle;

  /// 화면 위에 크게 보여 주고 음성으로 읽어 줄 안내 문구.
  final String guide;

  /// 본문에 별도 안내가 있는 화면은 공통 안내 띠만 생략한다.
  final bool showGuide;
  final bool keepGuideEndingTogether;

  /// 안내문과 본문을 함께 스크롤하는 노트 카드로 표시한다.
  final bool notebook;

  /// [notebook] 종이에서 꾸밈(뚫린 구멍, 제목 아래 밑줄)을 뺀다. 로그인·회원가입에 쓴다.
  final bool notebookPlain;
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

  /// [brand] 옆에 [brandIcon] 대신 붙일 그림(카페는 그 카페 로고).
  final Widget? brandLogo;

  /// [brand] 모양일 때 위에 보여 줄 단계 이름들(예: 방법·메뉴·확인·결제).
  final List<String>? stepLabels;

  /// 음성 인식 결과를 화면에서 처리. 알아들었으면 true를 돌려주세요.
  final Future<bool> Function(String heard)? onVoice;

  /// 맨 위 줄 오른쪽, 버튼들 앞에 두는 작은 위젯(예: 가진 크레딧).
  final Widget? trailing;

  /// 회원 홈에서만 지정하는 왼쪽 메뉴 버튼과 서랍.
  final Widget? leading;
  final Widget? drawer;

  /// 미션 기록에 남길 단계 이름. 없으면 [stepLabels]의 [step]번째 이름을 쓰고,
  /// 그것도 없으면 이 화면은 기록하지 않는다.
  final String? stepName;

  @override
  State<KioskScaffold> createState() => _KioskScaffoldState();
}

/// 업종 아이콘 → 홈 화면의 수채화 업종 그림.
final Map<int, String> _stickerForIcon = {
  Icons.local_cafe.codePoint: 'cafe',
  Icons.train.codePoint: 'train',
  Icons.local_hospital.codePoint: 'hospital',
  Icons.fastfood.codePoint: 'fastfood',
  Icons.local_movies_outlined.codePoint: 'cinema',
  Icons.flight_takeoff.codePoint: 'airport',
};

/// 제목 맨 앞의 이모지(예: '☕ 카페 고르기') → (그림, 이모지를 뺀 제목).
(String, String)? _stickerForTitle(String title) {
  const emoji = {
    '☕': 'cafe',
    '🚆': 'train',
    '🚄': 'train',
    '🏥': 'hospital',
    '🍔': 'fastfood',
    '🎬': 'cinema',
    '✈️': 'airport',
  };
  for (final e in emoji.entries) {
    if (title.startsWith('${e.key} ')) {
      return (e.value, title.substring(e.key.length + 1));
    }
  }
  return null;
}

/// 맨 위 줄의 수채화 업종 그림. 매장 색 머리 위에서는 종이색 작은 판에 올린다.
class _HeaderSticker extends StatelessWidget {
  const _HeaderSticker(this.type, {this.framed = true, this.badge});

  final String type;
  final bool framed;

  /// 그림 판의 바탕색(매장 색). 없으면 흰색.
  final Color? badge;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/illustrations/categories/$type.webp',
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    if (!framed) return SizedBox(width: 44, height: 36, child: image);
    return Container(
      width: 44,
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: badge ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ToneColors.ink, width: 2),
        boxShadow: const [
          BoxShadow(color: ToneColors.ink, offset: Offset(2, 2)),
        ],
      ),
      child: image,
    );
  }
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

  /// 오른쪽 위 소리 단추: 음성 안내를 켜고 끈다(환경설정의 음성 안내와 같은 값).
  /// 켜면 이 화면 안내를 바로 읽어 주고, 끄면 읽던 것을 멈춘다.
  void _toggleVoiceGuide() {
    final settings = AppSettingsScope.of(context);
    final on = !settings.voiceGuideEnabled;
    settings.setVoiceGuideEnabled(on);
    if (on) {
      voice.speak(widget.guide);
    } else {
      voice.stopGuide();
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            on ? '음성 안내를 켰어요' : '음성 안내를 껐어요',
            style: const TextStyle(fontSize: 20),
          ),
        ),
      );
  }

  /// 듣기 창의 글. 공항처럼 다른 언어로 말하고 있으면 그 언어로 쓴다.
  static String _v(String ko, String en, String ja, String zh) =>
      switch (voice.language) {
        'en' => en,
        'ja' => ja,
        'zh' => zh,
        _ => ko,
      };

  Future<void> _listen() async {
    final partial = ValueNotifier<String>('');
    // 듣는 동안 큰 안내 창을 띄워 둡니다.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.mic, size: 36, color: Colors.red),
            const SizedBox(width: 12),
            Text(
              _v('듣고 있어요', 'Listening', '聞いています', '正在聆听'),
              style: const TextStyle(fontSize: 26),
            ),
          ],
        ),
        content: ValueListenableBuilder<String>(
          valueListenable: partial,
          builder: (_, words, _) => Text(
            words.isEmpty
                ? _v(
                    '천천히 말씀해 주세요',
                    'Please speak slowly',
                    'ゆっくり話してください',
                    '请慢慢说',
                  )
                : words,
            style: const TextStyle(fontSize: 24),
          ),
        ),
        actions: [
          TextButton(
            onPressed: voice.stopListening,
            child: Text(
              _v('그만 듣기', 'Stop', 'やめる', '停止'),
              style: const TextStyle(fontSize: 20),
            ),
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
                    ? _v(
                        '"$heard" 라고 들었어요. 다시 말씀해 주세요.',
                        'I heard "$heard". Please try again.',
                        '「$heard」と聞こえました。もう一度どうぞ。',
                        '听到的是"$heard"。请再说一遍。',
                      )
                    : '"$heard" 라고 들었어요')
              : (voice.language == 'ko'
                    ? (voice.lastError ?? '다시 말씀해 주세요.')
                    : _v('', 'Please try again.', 'もう一度どうぞ。', '请再说一遍。')),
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
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.KioskScaffold(title: widget.title, guide: widget.guide, body: widget.body, step: widget.step, totalSteps: widget.totalSteps, bottom: widget.bottom, showMic: widget.showMic, showAd: widget.showAd, showGuide: widget.showGuide, wrapTitle: widget.wrapTitle, brand: widget.brand, brandIcon: widget.brandIcon, brandLogo: widget.brandLogo, stepLabels: widget.stepLabels, onVoice: widget.onVoice, trailing: widget.trailing, leading: widget.leading, drawer: widget.drawer, stepName: widget.stepName, keepGuideEndingTogether: widget.keepGuideEndingTogether, notebook: widget.notebook, notebookPlain: widget.notebookPlain);
    final theme = Theme.of(context);
    final brand = widget.brand;
    final kiosk = brand != null;
    final hasStep = widget.step != null && widget.totalSteps != null;
    final voiceOn = AppSettingsScope.of(context).voiceGuideEnabled;
    final kioskSticker = kiosk ? _stickerForIcon[widget.brandIcon.codePoint] : null;
    final titleSticker = kiosk ? null : _stickerForTitle(widget.title);
    final paperHeader = titleSticker != null;
    // 각 키오스크가 정해 둔 매장 색(머리 바탕으로 쓰던 색).
    final brandColor =
        theme.appBarTheme.backgroundColor ?? theme.colorScheme.primary;
    return Listener(
      onPointerDown: (_) => missionTracker.touch(this),
      child: Scaffold(
        backgroundColor: widget.notebook ? NotebookSheet.background : null,
        drawer: widget.drawer,
        appBar: AppBar(
          leading: widget.leading,
          // 연습 흐름의 맨 위 줄: 홈 화면과 같은 수채화 업종 그림을 붙이고,
          // 매장 색 머리는 아래 모서리를 둥글린다. 아직 매장을 고르기 전이면 종이색 머리.
          // 힙한 흰 머리: 매장 색은 그림 판에만 쓰고, 바탕은 흰색·검정 밑줄로 통일한다.
          backgroundColor: paperHeader || kiosk ? Colors.white : null,
          foregroundColor: paperHeader || kiosk ? ToneColors.ink : null,
          iconTheme: paperHeader || kiosk
              ? const IconThemeData(color: ToneColors.ink)
              : null,
          actionsIconTheme: paperHeader || kiosk
              ? const IconThemeData(color: ToneColors.ink)
              : null,
          titleTextStyle: paperHeader || kiosk
              ? const TextStyle(
                  color: ToneColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.3,
                )
              : null,
          shape: paperHeader || kiosk
              ? const Border(
                  bottom: BorderSide(color: ToneColors.ink, width: 2),
                )
              : null,
          title: kiosk
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    widget.brandLogo ??
                        (kioskSticker != null
                            ? _HeaderSticker(kioskSticker, badge: brandColor)
                            : Icon(widget.brandIcon, size: 28)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(brand, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                )
              : titleSticker != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _HeaderSticker(titleSticker.$1, framed: false),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(titleSticker.$2, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                )
              : widget.wrapTitle
              ? Text(widget.title, softWrap: true, maxLines: 2)
              : Text(widget.title),
          actions: [
            ?widget.trailing,
            // 음성 안내를 켜고 끈다. 켜져 있으면 소리 아이콘, 꺼져 있으면 음소거 아이콘.
            IconButton(
              tooltip: voiceOn ? '음성 안내 끄기' : '음성 안내 켜기',
              iconSize: 32,
              icon: Icon(voiceOn ? Icons.volume_up : Icons.volume_off),
              onPressed: _toggleVoiceGuide,
            ),
            IconButton(
              tooltip: '환경설정',
              iconSize: 32,
              icon: const Icon(Icons.settings),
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
                  decoration: BoxDecoration(
                    color: ToneColors.practice.fill,
                    border: Border(
                      bottom: BorderSide(color: ToneColors.practice.border),
                    ),
                  ),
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
              Expanded(
                child: widget.notebook
                    ? NotebookSheet(
                        heading: widget.guide,
                        plain: widget.notebookPlain,
                        child: widget.body,
                      )
                    : widget.body,
              ),
              if (widget.showAd) const AdBanner(),
              if (kiosk && widget.bottom != null)
                Container(
                  // 그림자 대신 종이색 바탕과 얇은 위 줄(연습 방식 화면 느낌).
                  decoration: const BoxDecoration(
                    color: ToneColors.paper,
                    border: Border(
                      top: BorderSide(color: NotebookPaper.rule),
                    ),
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
    // 키오스크마다 색이 달라도 연습을 돕는 단계 줄은 연습 방식 화면과 같은 세이지 톤으로 둔다.
    const tone = ToneColors.practice;
    // 단계가 많으면(공항 체크인 6단계) 한 줄에 다 들어가지 않으니 지금 단계 이름만 적는다.
    final compact = labels.length > 5;
    return Container(
      decoration: const BoxDecoration(
        color: ToneColors.paper,
        border: Border(bottom: BorderSide(color: NotebookPaper.rule)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0)
              Container(
                width: 6,
                height: 2,
                color: i < current ? tone.accent : tone.border,
              ),
            Expanded(
              // 단계가 많으면 지금 단계에 자리를 더 줘서 이름이 한 줄에 들어가게 한다.
              flex: compact && i + 1 == current ? 3 : 1,
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                runSpacing: 2,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < current ? tone.accent : tone.fill,
                      border: Border.all(
                        color: i < current ? tone.accent : tone.border,
                      ),
                    ),
                    child: i + 1 < current
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : Text(
                            '${i + 1}',
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: i < current ? Colors.white : tone.accent,
                            ),
                          ),
                  ),
                  // 단계가 많으면(공항 체크인 6단계) 지금 단계 이름만 적는다.
                  if (!compact || i + 1 == current)
                    Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: i + 1 == current
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: i + 1 == current
                            ? ToneColors.ink
                            : ToneColors.mutedInk,
                      ),
                    ),
                ],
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
  const _CoachBar({
    required this.guide,
    required this.keepEndingTogether,
    this.onMic,
  });
  final bool keepEndingTogether;

  final String guide;
  final VoidCallback? onMic;

  @override
  Widget build(BuildContext context) {
    // 실제 기계에는 없는 도우미 말이라, 연습하기 카드와 같은 세이지 톤으로 키오스크와 구분한다.
    const tone = ToneColors.practice;
    const style = TextStyle(
      fontSize: 20,
      height: 1.3,
      fontWeight: FontWeight.w700,
      color: ToneColors.ink,
    );
    return Container(
      decoration: BoxDecoration(
        color: tone.fill,
        border: Border(bottom: BorderSide(color: tone.border)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          ToneDot(icon: Icons.record_voice_over, color: tone.accent, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: keepEndingTogether
                ? KoreanGuideText(guide, style: style)
                : Text(guide, style: style),
          ),
          if (onMic != null)
            IconButton.filled(
              tooltip: '말로 하기',
              iconSize: 26,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: tone.accent,
                side: BorderSide(color: tone.border),
              ),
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
    const tone = ToneColors.mission;
    const body = TextStyle(fontSize: 21, height: 1.45, color: ToneColors.ink);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => ToneDialog(
        title: '힌트',
        sticker: ToneDot(
          icon: Icons.lightbulb_outline_rounded,
          color: tone.accent,
          size: 44,
        ),
        actions: [
          FilledButton(
            style: toneFilledButton(tone),
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('알겠어요'),
          ),
        ],
        child: m.hints.isEmpty
            ? const Text('이 미션은 힌트가 없어요.', style: body)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < m.hints.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ToneCard(
                        tone: tone,
                        fill: Colors.white,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HintNumber(i + 1, tone: tone),
                            const SizedBox(width: 10),
                            Expanded(child: Text(m.hints[i], style: body)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  static const _ink = ToneColors.ink;
  static const _textStyle = TextStyle(
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: _ink,
  );

  /// 접었을 때 보여 주는 줄 수. 이보다 긴 미션은 눌러서 펼쳐 본다.
  static const _closedLines = 2;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Mission?>(
      valueListenable: currentMission,
      builder: (context, m, _) {
        if (m == null) return const SizedBox.shrink();
        return ValueListenableBuilder<bool>(
          valueListenable: _missionBannerOpen,
          builder: (context, open, _) => _banner(context, m, open),
        );
      },
    );
  }

  /// 배너는 눌러야 할 단추를 가리지 않게 작게 둔다. 글은 화면 너비를 거의 다 쓰고,
  /// 남은 시간과 힌트는 오른쪽에 세로로 쌓는다. 긴 미션은 두 줄만 보이고 누르면 펼쳐진다.
  Widget _banner(BuildContext context, Mission m, bool open) {
    // 카페는 가게마다 메뉴가 달라서, 어느 카페에서 하는 미션인지 늘 함께 적는다.
    final place = m.placeName;
    final text = place == null ? '미션: ${m.goal}' : '미션: $place에서 ${m.goal}';
    final limit = m.timeLimitSec;
    const tone = ToneColors.mission;
    return Material(
      color: tone.fill,
      shape: Border(bottom: BorderSide(color: tone.border)),
      child: InkWell(
        onTap: () => _missionBannerOpen.value = !open,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 미션하기 카드의 클립보드 그림. 이 줄이 미션 목표라는 걸 그림으로 알린다.
              const ToneSticker.mission(size: 34),
              const SizedBox(width: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final long = _isLong(context, text, box.maxWidth);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          text,
                          maxLines: open ? null : _closedLines,
                          overflow: open ? null : TextOverflow.ellipsis,
                          style: _textStyle,
                        ),
                        if (long)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                open ? Icons.expand_less : Icons.expand_more,
                                size: 22,
                                color: _ink,
                              ),
                              Flexible(
                                child: Text(
                                  open ? '접기' : '눌러서 모두 보기',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 6),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (limit != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8, top: 2),
                      child: _MissionCountdown(limitSec: limit),
                    ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: Colors.white,
                      foregroundColor: tone.accent,
                      side: BorderSide(color: tone.border),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => _showHints(context, m),
                    icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                    label: const Text(
                      '힌트',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// [text]가 접었을 때의 줄 수를 넘는지. 넘을 때만 '펼치기'를 보여 준다.
  bool _isLong(BuildContext context, String text, double width) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(_textStyle),
      ),
      maxLines: _closedLines,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final long = painter.didExceedMaxLines;
    painter.dispose();
    return long;
  }
}

/// 힌트 번호 동그라미.
class _HintNumber extends StatelessWidget {
  const _HintNumber(this.n, {required this.tone});
  final int n;
  final ToneColors tone;

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: tone.accent, shape: BoxShape.circle),
    child: Text(
      '$n',
      textScaler: TextScaler.noScaling,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
  );
}

/// 미션 배너를 펼쳐 두었는지. 화면을 넘어가도 그대로 둔다.
final ValueNotifier<bool> _missionBannerOpen = ValueNotifier<bool>(false);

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
    // 배너를 작게 두려고 글씨를 본문보다 조금 작게 쓴다.
    const style = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: ToneColors.ink,
    );
    if (left <= 0) {
      return Text(
        '⏱ 시간 초과',
        style: style.copyWith(color: ToneColors.retry.accent),
      );
    }
    final sec = (left % 60).toString().padLeft(2, '0');
    return Text('⏱ ${left ~/ 60}:$sec', style: style);
  }
}
