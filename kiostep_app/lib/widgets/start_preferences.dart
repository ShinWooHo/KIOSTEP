import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';

/// 회원가입에서 본인 확인(얼굴로 나이 확인)을 마친 뒤 처음 쓸 환경을 묻는다.
/// 1) 소리로 안내할지  2) 직관적인(예전 파란) 화면으로 할지.
/// 둘 다 설정에서 언제든 바꿀 수 있다. 기본은 새 화면이다.
Future<void> askStartPreferences(BuildContext context) async {
  final settings = AppSettingsScope.of(context);
  if (!settings.voiceGuideEnabled) {
    final voiceOn = await _ask(
      context,
      key: 'ask-voice',
      title: '소리로 안내해 드릴까요?',
      detail: '화면이 바뀔 때마다 할 일을 읽어 드려요.',
    );
    if (voiceOn) settings.setVoiceGuideEnabled(true);
    if (!context.mounted) return;
  }
  final classic = await _ask(
    context,
    key: 'ask-classic-ui',
    title: '직관적인 화면으로 할까요?',
    detail: '익숙한 파란 화면과 큰 단추로 보여 드려요.\n설정에서 언제든 바꿀 수 있어요.',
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
