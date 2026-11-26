import 'package:material_ui/material_ui.dart';

import 'app_settings.dart';
import 'voice_service.dart';

/// 숫자 끝소리에 받침이 있는지 (영·일·삼·육·칠·팔은 받침이 있다).
const Map<String, bool> _digitBatchim = {
  '0': true, '1': true, '2': false, '3': true, '4': false,
  '5': false, '6': true, '7': true, '8': true, '9': false,
};

/// 말의 끝 글자에 받침이 있는지. 끝의 괄호·점·공백은 빼고 본다.
/// 한글도 숫자도 아니면(예: KTX) 받침이 없다고 본다.
bool hasBatchim(String word) {
  final text = word.replaceAll(RegExp(r'[\s)\].·]+$'), '');
  if (text.isEmpty) return false;
  final last = text.substring(text.length - 1);
  final code = last.codeUnitAt(0);
  if (code >= 0xAC00 && code <= 0xD7A3) return (code - 0xAC00) % 28 != 0;
  return _digitBatchim[last] ?? false;
}

/// "승차권 사기" → "승차권 사기를 선택했어요", "부산" → "부산을 선택했어요"
String chosenSentence(String label) =>
    '$label${hasBatchim(label) ? '을' : '를'} 선택했어요';

/// 누르거나 말로 고른 것을 소리 내어 알려 준다(음성 안내를 켰을 때만).
/// [sentence]를 주면 "~을 선택했어요" 대신 그 문장을 읽는다.
void sayChoice(BuildContext context, String label, {String?
sentence}) {
  if (!AppSettingsScope.of(context).voiceGuideEnabled) return;
  voice.speakTap(sentence ?? chosenSentence(label));
}

/// 버튼에 붙이는 도우미. 누르면 먼저 "~을 선택했어요"라고 읽고 [action]을 한다.
/// 예) onPressed: sayAnd(context, '승차권 사기', _start)
VoidCallback sayAnd(
  BuildContext context,
  String label,
  VoidCallback action, {
    String? sentence,
}) {
  return () {
    sayChoice(context, label, sentence: sentence);
    action();
  };
}
