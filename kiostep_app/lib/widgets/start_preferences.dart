import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import '../core/voice_service.dart';

/// 회원가입에서 본인 확인(얼굴로 나이 확인)을 통과한 사람에게만 처음 쓸 화면 모양을 묻는다.
///
/// 크레딧, 음성 안내 권유, 직관적인 화면 권유는 모두 서버의 한 기준을 쓴다:
/// 출생연도로 센 나이 55세 이상(반드시) + AI가 어림한 나이 45세 이상 + 둘의 차이 20살 안쪽.
/// 그래서 부르는 쪽은 확인됐을 때만 이 함수를 부른다. 소리 안내는 바로 앞 얼굴 확인 창에서
/// 이미 물었으므로 여기서 다시 묻지 않는다. 기본은 새 화면이고, 설정에서 언제든 바꿀 수 있다.
Future<void> askStartPreferences(BuildContext context) async {
  final settings = AppSettingsScope.of(context);
  const title = '직관적인 화면으로 할까요?';
  const detail = '익숙한 파란 화면과 큰 단추로 보여 드려요.\n설정에서 언제든 바꿀 수 있어요.';
  // 소리 안내를 켠 사람에게는 질문을 읽어 준다.
  if (settings.voiceGuideEnabled) {
    voice.speak('$title 익숙한 파란 화면과 큰 단추로 보여 드려요.');
  }
  final classic = await _ask(
    context,
    key: 'ask-classic-ui',
    title: title,
    detail: detail,
  );
  settings.setClassicUi(classic);
}

Future<bool> _ask(
  BuildContext context, {
  required String key,
  required String title,
  required String detail,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      key: ValueKey(key),
      scrollable: true,
      title: Text(title, style: const TextStyle(fontSize: 24)),
      content: Text(detail, style: const TextStyle(fontSize: 20, height: 1.4)),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('아니요', style: TextStyle(fontSize: 21)),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(minimumSize: const Size(96, 52)),
          child: const Text('네', style: TextStyle(fontSize: 21)),
        ),
      ],
    ),
  );
  return answer ?? false;
}
