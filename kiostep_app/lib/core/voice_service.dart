import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// 음성 안내(TTS) / 음성 인식(STT).
/// 화면은 [voice]만 사용하므로, 구현을 바꿀 때 이 파일만 고치면 됩니다.
abstract class VoiceService {
  /// 화면 안내 문구를 소리 내어 읽습니다.
  Future<void> speak(String text);

  /// 방금 누른 것의 이름을 짧게 읽습니다(예: "아메리카노", "따뜻하게").
  /// 바로 뒤에 [speak]로 화면 안내가 오면, 이 말이 끝난 다음에 이어서 읽습니다.
  Future<void> speakTap(String text);

  /// 읽고 있던 안내를 멈춥니다.
  Future<void> stop();

  Future<void> stopGuide();

  /// 사용자의 말을 듣고 인식된 문장을 돌려줍니다. 실패하면 null.
  /// [onPartial]로 듣는 도중의 중간 결과를 받을 수 있습니다.
  Future<String?> listen({ValueChanged<String>? onPartial});

  /// 듣기를 중단합니다.
  Future<void> stopListening();

  /// 마지막 오류를 사람이 읽을 수 있는 문장으로.
  String? get lastError;

  /// 읽어 주는 소리의 크기([volume], 0.0 ~ 1.0)와 빠르기([rate], 0.0 ~ 1.0)를 바꾼다.
  /// 다음에 읽는 말부터 적용된다.
  Future<void> configure({double? volume, double? rate});

  /// 읽어 주고 알아듣는 말의 언어: ko(기본), en, ja, zh.
  /// 공항 키오스크처럼 화면 언어를 고를 때 바꾸고, 나오면 ko로 돌린다.
  String get language;
  void setLanguage(String code);
}

/// 언어 코드 → 읽어 주기(TTS)·알아듣기(STT) 지역 이름.
const voiceLocales = {
  'ko': ('ko-KR', 'ko_KR'),
  'en': ('en-US', 'en_US'),
  'ja': ('ja-JP', 'ja_JP'),
  'zh': ('zh-CN', 'zh_CN'),
};

/// flutter_tts + speech_to_text 를 쓰는 실제 구현. 기본은 한국어.
class DeviceVoiceService implements VoiceService {
  String _language = 'ko';

  /// TTS 엔진에 마지막으로 맞춘 언어. 읽기 직전에 [_language]와 다르면 바꾼다.
  String? _ttsLanguage;

  @override
  String get language => _language;

  @override
  void setLanguage(String code) {
    if (voiceLocales.containsKey(code)) _language = code;
  }

  String get _sttLocale => voiceLocales[_language]!.$2;

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _ttsReady = false;
  bool? _sttReady;
  Completer<String?>? _listening;
  Timer? _finalResultTimer;
  String _lastWords = '';
  String? _lastError;

  @override
  String? get lastError => _lastError;

  /// 설정에서 고른 소리 크기와 빠르기. 빠르기는 고령층을 위해 조금 천천히 시작한다.
  double _volume = 1.0;
  double _rate = 0.45;

  Future<void> _initTts() async {
    if (_ttsReady) return;
    await _tts.setSpeechRate(_rate);
    await _tts.setVolume(_volume);
    await _tts.awaitSpeakCompletion(true);
    _ttsReady = true;
  }

  @override
  Future<void> configure({double? volume, double? rate}) async {
    if (volume != null) _volume = volume.clamp(0.0, 1.0).toDouble();
    if (rate != null) _rate = rate.clamp(0.0, 1.0).toDouble();
    if (!_ttsReady) return; // 처음 읽을 때 위 값으로 맞춘다
    try {
      if (volume != null) await _tts.setVolume(_volume);
      if (rate != null) await _tts.setSpeechRate(_rate);
    } catch (e) {
      debugPrint('[음성 안내 오류] $e');
    }
  }

  /// 가장 최근에 요청한 말의 번호. 기다리던 말이 그 사이 밀려났는지 볼 때 쓴다.
  int _speechSeq = 0;

  /// 읽는 중인 '누른 것 이름'. 다 읽으면 null.
  Future<void>? _tapSpeech;

  /// 멈춤(stop)·읽기(speak) 명령을 한 줄로 세운다.
  /// 두 말이 거의 동시에 오면 명령이 "멈춤, 멈춤, 읽기, 읽기"로 섞여서
  /// 엔진이 (이미 읽는 중이라며) 나중 말을 버리고 먼저 말을 읽기 때문이다.
  Future<void> _queue = Future<void>.value();

  /// [id]가 아직 가장 최근 요청이면 앞의 말을 끊고 [text]를 읽는다.
  /// 돌려주는 Future는 다 읽거나, 다른 말에 끊기거나, 건너뛰면 끝난다.
  Future<void> _say(String text, int id) {
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    _queue = _queue.then((_) async {
      if (id != _speechSeq) {
        finish(); // 그사이 더 새 말이 들어왔다
        return;
      }
      try {
        await _initTts();
        await _tts.stop();
        if (_ttsLanguage != _language) {
          // 읽기 줄 안에서 바꿔야, 언어를 바꾸기 전에 부탁한 말이 새 언어로 읽히지 않는다.
          await _tts.setLanguage(voiceLocales[_language]!.$1);
          _ttsLanguage = _language;
        }
        // 읽기는 시작만 시키고 줄은 바로 비운다. 다음 말이 와서 끊을 수 있게.
        _tts
            .speak(text)
            .then(
              (_) => finish(),
              onError: (Object e) {
                debugPrint('[음성 안내 오류] $e');
                finish();
              },
            );
      } catch (e) {
        debugPrint('[음성 안내 오류] $e');
        finish();
      }
    });
    return done.future;
  }

  @override
  Future<void> speak(String text) async {
    final tap = _tapSpeech;
    if (tap != null) {
      // 방금 누른 것의 이름을 끊지 않고, 다 읽은 뒤에 안내를 잇는다.
      // (번호는 기다린 뒤에 올린다. 먼저 올리면 기다리던 그 말이 밀려나 버린다.)
      final before = _speechSeq;
      await tap.timeout(const Duration(seconds: 8), onTimeout: () {});
      if (before != _speechSeq) return; // 기다리는 사이 다른 말이 들어왔다
    }
    await _say(text, ++_speechSeq);
  }

  @override
  Future<void> speakTap(String text) {
    final speech = _say(text, ++_speechSeq);
    _tapSpeech = speech;
    return speech.whenComplete(() {
      if (identical(_tapSpeech, speech)) _tapSpeech = null;
    });
  }

  @override
  Future<void> stop() async {
    _speechSeq++; // 기다리던 안내도 읽지 않게
    _queue = _queue.then((_) async {
      try {
        await _tts.stop();
      } catch (_) {}
    });
    await _queue;
  }

  @override
  Future<void> stopGuide() async {
    if (_tapSpeech != null) return;
    await stop();
  }

  Future<bool> _initStt() async {
    _sttReady ??= await _stt.initialize(
      onError: _onSttError,
      onStatus: _onSttStatus,
    );
    return _sttReady!;
  }

  void _onSttError(SpeechRecognitionError e) {
    debugPrint('[음성 인식 오류] ${e.errorMsg}');
    _lastError = switch (e.errorMsg) {
      'error_no_match' ||
      'error_speech_timeout' => '말씀을 알아듣지 못했어요. 다시 말씀해 주세요.',
      'error_audio' || 'error_audio_error' => '마이크를 사용할 수 없어요.',
      'error_network' || 'error_network_timeout' => '인터넷 연결을 확인해 주세요.',
      'error_permission' ||
      'error_insufficient_permissions' => '마이크 권한을 허용해 주세요.',
      _ => '음성 인식에 실패했어요. (${e.errorMsg})',
    };
    _finish(null);
  }

  void _onSttStatus(String status) {
    debugPrint('[음성 인식 상태] $status');
    if (_listening == null) return;
    if (status == SpeechToText.doneStatus) {
      _finish(_lastWords.isEmpty ? null : _lastWords);
    } else if (status == SpeechToText.notListeningStatus) {
      // Android는 마이크가 닫힌 뒤 마지막 단어를 보낼 수 있다.
      // 최종 결과나 done이 오지 않는 기기에서만 마지막 중간 결과를 쓴다.
      _finalResultTimer ??= Timer(SpeechToText.defaultFinalTimeout, () {
        _finish(_lastWords.isEmpty ? null : _lastWords);
      });
    }
  }

  void _finish(String? words) {
    _finalResultTimer?.cancel();
    _finalResultTimer = null;
    final c = _listening;
    if (c != null && !c.isCompleted) c.complete(words);
    _listening = null;
  }

  @override
  Future<String?> listen({ValueChanged<String>? onPartial}) async {
    _lastError = null;
    await stop(); // 안내 음성이 마이크에 들어가지 않게
    if (!await _initStt()) {
      _lastError = '이 기기에서는 음성 인식을 쓸 수 없어요. (마이크 권한 또는 음성 인식 서비스 확인)';
      return null;
    }
    _finish(null); // 이전 듣기가 남아 있으면 정리
    _lastWords = '';
    final c = Completer<String?>();
    _listening = c;
    await _stt.listen(
      onResult: (r) {
        if (!identical(_listening, c)) return;
        if (r.recognizedWords.isNotEmpty) {
          _lastWords = r.recognizedWords;
          onPartial?.call(_lastWords);
        }
        if (r.finalResult) _finish(_lastWords.isEmpty ? null : _lastWords);
      },
      listenOptions: SpeechListenOptions(
        localeId: _sttLocale,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
      ),
    );
    return c.future;
  }

  @override
  Future<void> stopListening() async {
    await _stt.stop();
  }
}

/// 테스트·웹 등 실제 음성 기능이 없을 때 쓰는 가짜 구현.
class FakeVoiceService implements VoiceService {
  @override
  String language = 'ko';

  @override
  void setLanguage(String code) => language = code;

  @override
  String? get lastError => '음성 인식은 준비 중입니다.';

  @override
  Future<void> speak(String text) async => debugPrint('[음성 안내] $text');

  @override
  Future<void> speakTap(String text) async => debugPrint('[누름 음성] $text');

  @override
  Future<void> stop() async {}

  @override
  Future<void> stopGuide() async {}

  @override
  Future<String?> listen({ValueChanged<String>? onPartial}) async => null;

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> configure({double? volume, double? rate}) async {}
}

/// 앱 전체에서 사용하는 음성 서비스.
VoiceService voice = DeviceVoiceService();
