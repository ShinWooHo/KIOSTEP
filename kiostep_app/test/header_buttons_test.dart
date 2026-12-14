import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/widgets/kiosk_scaffold.dart';
import 'package:material_ui/material_ui.dart';

/// 읽어 준 말과 멈춘 횟수를 적어 둔다.
class _RecordingVoice extends FakeVoiceService {
  final spoken = <String>[];
  int stops = 0;

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stopGuide() async => stops++;
}

/// 모든 화면 오른쪽 위의 소리 단추(음성 안내 켜기·끄기)와 톱니바퀴(환경설정).
void main() {
  late _RecordingVoice speaking;
  late AppSettings settings;

  Future<void> open(WidgetTester tester) async {
    speaking = _RecordingVoice();
    voice = speaking;
    settings = AppSettings();
    await tester.pumpWidget(
      AppSettingsScope(
        settings: settings,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const KioskScaffold(
            title: '연습',
            guide: '메뉴를 골라 주세요.',
            body: SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('소리 단추로 음성 안내를 켜면 안내를 읽어 주고, 끄면 멈춘다', (tester) async {
    await open(tester);
    // 처음에는 꺼져 있어 음소거 아이콘이고, 아무것도 읽지 않는다.
    expect(find.byIcon(Icons.volume_off), findsOneWidget);
    expect(speaking.spoken, isEmpty);

    await tester.tap(find.byTooltip('음성 안내 켜기'));
    await tester.pumpAndSettle();
    expect(settings.voiceGuideEnabled, isTrue);
    expect(find.byIcon(Icons.volume_up), findsOneWidget);
    expect(speaking.spoken, ['메뉴를 골라 주세요.']);
    expect(find.text('음성 안내를 켰어요'), findsOneWidget);

    await tester.tap(find.byTooltip('음성 안내 끄기'));
    await tester.pumpAndSettle();
    expect(settings.voiceGuideEnabled, isFalse);
    expect(find.byIcon(Icons.volume_off), findsOneWidget);
    expect(speaking.stops, 1);
    expect(find.text('음성 안내를 껐어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('톱니바퀴를 누르면 환경설정으로 간다', (tester) async {
    await open(tester);
    expect(find.byIcon(Icons.text_fields), findsNothing);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(find.text('환경설정'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
