import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/voice_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flutter_tts');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// 엔진에 들어간 읽기 명령(글자).
  late List<String> spoken;

  setUp(() {
    spoken = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'speak') {
        // 기기(Android)에서는 {text, focus}, 그 밖에는 글자만 온다.
        final a = call.arguments;
        spoken.add((a is Map ? a['text'] : a) as String);
      }
      return 1;
    });
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('누른 것이 잇달아 오면 마지막 말을 읽는다', () async {
    final v = DeviceVoiceService();
    v.speakTap('확인을 선택했어요');
    await v.speakTap('카드를 꽂았어요');
    expect(spoken.last, '카드를 꽂았어요');
    expect(spoken, isNot(contains('확인을 선택했어요')));
  });

  test('누른 말을 다 읽은 뒤 화면 안내를 읽는다', () async {
    final v = DeviceVoiceService();
    v.speakTap('부산을 선택했어요');
    await v.speak('언제 가시나요?');
    expect(spoken, ['부산을 선택했어요', '언제 가시나요?']);
  });
}