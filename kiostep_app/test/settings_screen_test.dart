import 'dart:async';
import 'dart:ui' show Tristate, SemanticsAction;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/screens/common/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

class _PreviewVoice extends FakeVoiceService {
  final samples = <(String, double, double)>[];
  Completer<void>? playing;
  double volume = 1, rate = .45;
  @override
  Future<void> configure({double? volume, double? rate}) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    this.volume = volume ?? this.volume;
    this.rate = rate ?? this.rate;
  }

  @override
  Future<void> speak(String text) async {
    expect(playing, isNull, reason: '앞선 미리 듣기가 끝나야 다음 문장을 재생한다.');
    samples.add((text, volume, rate));
    playing = Completer<void>();
    await playing!.future;
  }

  @override
  Future<void> stop() async {
    playing?.complete();
    playing = null;
  }
}

Future<AppSettings> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1.2,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final settings = AppSettings()..setTextScale(scale);
  await tester.pumpWidget(
    AppSettingsScope(
      settings: settings,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              AppSettingsScope.of(context).textScale,
            ),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const SettingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return settings;
}

void main() {
  late _PreviewVoice speaker;
  setUp(() {
    speaker = _PreviewVoice();
    voice = speaker;
  });

  testWidgets('글씨 선택은 전역 배율을 한 번 적용하고 작은 화면에서도 한 줄의 버튼으로 접근한다', (tester) async {
    final settings = await _open(
      tester,
      size: const Size(320, 640),
      scale: 1.4,
    );
    final choices = find.byType(OutlinedButton);
    for (final (index, (label, scale))
        in AppSettings.textScaleOptions.indexed) {
      await tester.tap(choices.at(index));
      await tester.pumpAndSettle();
      expect(settings.textScale, scale);
      expect(
        MediaQuery.textScalerOf(tester.element(find.text('이 크기로 글씨가 보여요.')))
            .scale(22),
        closeTo(22 * scale, .001),
      );
      final selected = tester
          .getSemantics(choices.at(index))
          .getSemanticsData();
      expect(selected.flagsCollection.isButton, isTrue);
      expect(selected.flagsCollection.isSelected, Tristate.isTrue);
      expect(selected.label, contains(label));
      for (var i = 0; i < 3; i++) {
        expect(tester.getSize(choices.at(i)).height, greaterThanOrEqualTo(48));
        expect(
          tester.getCenter(choices.at(i)).dy,
          closeTo(tester.getCenter(choices.first).dy, .1),
        );
      }
    }
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(scroll.maxScrollExtent, greaterThan(0));
    final play = find.widgetWithText(FilledButton, '들어 보기');
    await tester.ensureVisible(play);
    await tester.pumpAndSettle();
    expect(play.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('두 조절 막대의 위치와 단계, 한계 버튼, 접근성 값이 일치한다', (tester) async {
    final settings = await _open(tester);
    final sliders = find.byType(Slider);
    final volume = sliders.first, rate = sliders.last;
    expect(tester.getRect(volume).left, tester.getRect(rate).left);
    expect(tester.getSize(volume).width, tester.getSize(rate).width);
    expect(tester.widget<Slider>(rate).divisions, 10);
    expect(tester.getSemantics(volume).getSemanticsData().value, '100%');
    expect(tester.getSemantics(rate).getSemanticsData().value, contains('6단계'));
    expect(
      tester
          .getSemantics(rate)
          .getSemanticsData()
          .hasAction(SemanticsAction.increase),
      isTrue,
    );
    IconButton button(String label) => tester.widget<IconButton>(
      find
          .widgetWithIcon(
            IconButton,
            label.endsWith('높이기') ? Icons.add : Icons.remove,
          )
          .at(label.startsWith('소리') ? 0 : 1),
    );
    expect(button('소리 크기 높이기').onPressed, isNull);
    for (var i = 0; i < 9; i++) {
      await tester.tap(find.byTooltip('소리 크기 낮추기'));
    }
    await tester.pump();
    expect(settings.voiceVolume, .1);
    expect(find.text('10%'), findsOneWidget);
    expect(button('소리 크기 낮추기').onPressed, isNull);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byTooltip('말 빠르기 높이기'));
    }
    await tester.pump();
    expect(settings.voiceRate, .7);
    expect(button('말 빠르기 높이기').onPressed, isNull);
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip('말 빠르기 낮추기'));
    }
    await tester.pump();
    expect(settings.voiceRate, .2);
    expect(button('말 빠르기 낮추기').onPressed, isNull);
    expect(tester.getSemantics(rate).getSemanticsData().value, contains('천천히'));
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump(const Duration(milliseconds: 40));
  });

  testWidgets('음성 안내가 꺼져도 최종 값으로 한 번만 재생하고 나가면 대기 중인 예시를 취소한다', (tester) async {
    final settings = await _open(tester);
    expect(settings.voiceGuideEnabled, isFalse);
    await tester.tap(find.text('꺼짐'));
    await tester.pumpAndSettle();
    expect(settings.voiceGuideEnabled, isTrue);
    await tester.tap(find.text('켜짐'));
    await tester.pumpAndSettle();
    expect(settings.voiceGuideEnabled, isFalse);
    Future<void> settleAudio() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pump(const Duration(milliseconds: 170));
    }

    // 화면 모양 단추가 위에 생겨서, 들어 보기 단추가 보이도록 내린다.
    await tester.ensureVisible(find.text('들어 보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('들어 보기'));
    await settleAudio();
    expect(speaker.samples, [('이 소리와 빠르기로 안내해 드려요.', 1.0, .45)]);
    await tester.tap(find.byTooltip('소리 크기 낮추기'));
    await tester.tap(find.byTooltip('소리 크기 낮추기'));
    await tester.tap(find.byTooltip('말 빠르기 높이기'));
    await tester.tap(find.text('들어 보기'));
    await tester.tap(find.text('들어 보기'));
    await settleAudio();
    expect(speaker.samples.length, 2);
    expect(speaker.samples.last, ('이 소리와 빠르기로 안내해 드려요.', .8, .5));
    await tester.tap(find.text('들어 보기'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 260));
    expect(speaker.samples.length, 2);
    expect(speaker.playing, isNull);
  });
}
