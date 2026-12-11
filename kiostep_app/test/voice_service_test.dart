import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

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

  testWidgets('마이크가 닫힌 뒤 들어오는 최종 단어까지 입력하고 종료 후 콜백은 무시한다', (tester) async {
    const speech = MethodChannel('plugin.csdcorp.com/speech_to_text');
    messenger.setMockMethodCallHandler(speech, (call) async => true);
    addTearDown(() => messenger.setMockMethodCallHandler(speech, null));
    Future<void> emit(String method, String value) =>
        messenger.handlePlatformMessage(
          speech.name,
          speech.codec.encodeMethodCall(MethodCall(method, value)),
          (_) {},
        );
    Future<void> result(String words, ResultType type) => emit(
      'textRecognition',
      jsonEncode(
        SpeechRecognitionResult.init([
          SpeechRecognitionWords(words, null, 1),
        ], type).toJson(),
      ),
    );

    final device = DeviceVoiceService();
    final displayed = <String>[];
    var completed = false;
    final heard = device
        .listen(onPartial: displayed.add)
        .whenComplete(() => completed = true);
    await tester.pump();
    await result('유 캔 씨', ResultType.partial);
    await emit('notifyStatus', 'notListening');
    await tester.pump();
    expect(completed, isFalse);
    await result('유 캔 씨 에브리씽', ResultType.finalResult);
    expect(await heard, '유 캔 씨 에브리씽');
    await device.stopListening();
    await tester.pump(const Duration(seconds: 2));

    final fallback = device.listen(onPartial: displayed.add);
    await tester.pump();
    await result('C1 C2', ResultType.partial);
    await emit('notifyStatus', 'notListening');
    await tester.pump(const Duration(seconds: 2));
    expect(await fallback, 'C1 C2');
    await result('C1 C2 C3', ResultType.finalResult);
    expect(displayed.last, 'C1 C2');
    await device.stopListening();
    await tester.pump(const Duration(seconds: 3));
  });
}
