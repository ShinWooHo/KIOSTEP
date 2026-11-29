import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../data/face_repository.dart';
import '../screens/common/face_check_dialog.dart';

/// F-A01 나이가 확인되지 않은 회원에게 크레딧을 쌓을 수 없다고 알리고,
/// 언제든 얼굴로 다시 확인할 수 있게 하는 카드.
/// 확인은 일주일 동안 유효하다. 기한이 지난 회원에게는 다시 확인해 달라고 한다(F-A02).
///
/// 확인되면 [onVerified]를 부른다. 이 카드를 치우는 일은 부른 쪽이 한다.
class AgeVerifyCard extends StatelessWidget {
  const AgeVerifyCard({
    super.key,
    required this.memberId,
    required this.onVerified,
    this.expired = false,
    this.repository,
    this.takePhoto,
  });

  final int memberId;
  final VoidCallback onVerified;

  /// F-A02 전에 확인했지만 일주일이 지나 다시 확인해야 하는 회원인지.
  final bool expired;

  /// 테스트에서 가짜 서버와 카메라를 넣는 자리.
  final FaceRepository? repository;
  final Future<Uint8List> Function()? takePhoto;

  Future<void> _verify(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final verified = await showFaceCheckDialog(
      context,
      memberId: memberId,
      repository: repository,
      takePhoto: takePhoto,
    );
    if (!verified) return;
    onVerified();
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          '나이가 확인됐어요. 이제 미션을 깨면 크레딧이 쌓여요.',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.accent, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            expired ? '나이를 다시 확인해 주세요' : '지금은 크레딧을 쌓을 수 없어요',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            expired
                ? '나이를 확인한 지 일주일이 지났어요. 다시 확인해야 크레딧을 쌓고 쓸 수 있어요.'
                : '나이 확인이 되지 않았어요. 얼굴을 비춰 확인하면 미션을 깰 때 크레딧이 쌓여요.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => _verify(context),
            child: Text(expired ? '얼굴로 다시 확인하기' : '얼굴로 나이 확인하기'),
          ),
        ],
      ),
    );
  }
}
