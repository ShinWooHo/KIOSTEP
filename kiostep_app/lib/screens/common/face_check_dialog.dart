import 'dart:async';
import 'dart:io' show File;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../../core/app_settings.dart';
import '../../widgets/notebook_theme.dart';
import '../../core/voice_service.dart';
import '../../data/auth_repository.dart';
import '../../data/face_repository.dart';

/// F-A01 얼굴로 나이를 확인하는 작은 창을 띄운다. 막 가입한 회원([memberId])에게 쓴다.
///
/// 얼굴이 가입할 때 적은 출생연도와 맞으면 true. 건너뛰었거나 확인하지 못했으면 false이고,
/// 그 회원은 크레딧을 쌓을 수 없다(가입은 그대로).
/// [repository]와 [takePhoto]는 테스트에서 서버와 카메라를 바꿔 끼우는 자리.
Future<bool> showFaceCheckDialog(
  BuildContext context, {
  required int memberId,
  int? birthYear,
  FaceRepository? repository,
  Future<Uint8List> Function()? takePhoto,
}) async {
  final outcome = await showFaceCheckOutcome(
    context,
    memberId: memberId,
    birthYear: birthYear,
    repository: repository,
    takePhoto: takePhoto,
  );
  return outcome == FaceCheckOutcome.verified;
}

/// 얼굴 확인 창이 어떻게 닫혔는지.
enum FaceCheckOutcome {
  /// 얼굴이 생년월일과 맞았다.
  verified,

  /// 건너뛰었다(크레딧은 쌓을 수 없다).
  skipped,

  /// 생년월일을 잘못 적은 것 같아 회원가입 칸으로 돌아간다.
  editBirth,
}

/// [showFaceCheckDialog]와 같지만, [allowEditBirth]이면 맞지 않았을 때
/// '생년월일 고치기'로 회원가입 칸에 돌아갈 수 있다(가입 직후에만 쓴다).
Future<FaceCheckOutcome> showFaceCheckOutcome(
  BuildContext context, {
  required int memberId,
  int? birthYear,
  bool allowEditBirth = false,
  FaceRepository? repository,
  Future<Uint8List> Function()? takePhoto,
}) async {
  final outcome = await showNotebookDialog<FaceCheckOutcome>(
    context: context,
    barrierDismissible: false,
    builder: (_) => FaceCheckDialog(
      memberId: memberId,
      birthYear: birthYear,
      allowEditBirth: allowEditBirth,
      repository: repository,
      takePhoto: takePhoto,
    ),
  );
  return outcome ?? FaceCheckOutcome.skipped;
}

enum _Stage { intro, camera, checking, offer, failed }

/// F-A01 앞 카메라로 얼굴을 비춰, 가입할 때 적은 출생연도와 맞는지 확인하는 작은 창.
///
/// 맞으면 크레딧을 쌓을 수 있고 음성 안내도 권한다. 기준은 서버가 정한다:
/// 출생연도로 센 나이 55세 이상(반드시) + AI가 어림한 나이 45세 이상 + 둘의 차이 20살 안쪽.
/// 어림한 값이라 틀릴 수 있으므로 설정을 바로 바꾸지 않고 '켜 드릴까요?' 하고 묻는다.
/// 카메라는 '카메라로 확인하기'를 누른 뒤에만 켜고, 건너뛸 수 있다.
/// 닫힐 때 나이가 확인됐는지(bool)를 돌려준다.
class FaceCheckDialog extends StatefulWidget {
  const FaceCheckDialog({
    super.key,
    required this.memberId,
    this.birthYear,
    this.allowEditBirth = false,
    this.repository,
    this.takePhoto,
  });

  /// 맞지 않았을 때 '생년월일 고치기' 단추를 보여 줄지. 가입 직후에만 켠다.
  final bool allowEditBirth;

  /// 나이를 확인할 회원.
  final int memberId;

  /// 회원이 적은 출생연도. 없으면 로그인한 회원의 것을 쓴다.
  /// 55세 아래라서 확인이 안 됐을 때 그 까닭을 알려 주는 데 쓴다.
  final int? birthYear;

  /// 테스트에서 가짜 서버를 넣는 자리.
  final FaceRepository? repository;

  /// 테스트에서 카메라 대신 쓸 사진. 값을 주면 카메라를 켜지 않는다.
  final Future<Uint8List> Function()? takePhoto;

  @override
  State<FaceCheckDialog> createState() => _FaceCheckDialogState();
}

class _FaceCheckDialogState extends State<FaceCheckDialog> {
  static const _voiceQuestion = '음성 안내를 켜 드릴까요?';
  static const _voiceDetail = '화면이 바뀔 때마다 안내를 소리 내어 읽어 드려요.';

  late final FaceRepository _repository = widget.repository ?? FaceRepository();

  _Stage _stage = _Stage.intro;
  CameraController? _camera;
  Timer? _timer;

  /// 사진을 찍기까지 남은 초.
  int _countdown = 3;

  /// 확인하지 못했을 때 보여 줄 까닭.
  String _failMessage = '';

  @override
  void dispose() {
    _timer?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  /// 창을 닫으며 나이가 확인됐는지 알린다.
  void _close(bool verified) => Navigator.of(context).pop(
    verified ? FaceCheckOutcome.verified : FaceCheckOutcome.skipped,
  );

  void _skip() => _close(false);

  void _editBirth() => Navigator.of(context).pop(FaceCheckOutcome.editBirth);

  /// 생년월일이 맞지 않아 실패했는지. 이때만 '생년월일 고치기'를 보여 준다.
  bool _birthMismatch = false;

  void _fail(String message, {bool birthMismatch = false}) {
    if (!mounted) return;
    setState(() {
      _stage = _Stage.failed;
      _failMessage = message;
      _birthMismatch = birthMismatch;
    });
  }

  Future<void> _start() async {
    if (widget.takePhoto != null) {
      setState(() => _stage = _Stage.checking);
      return _check(await widget.takePhoto!());
    }
    setState(() {
      _stage = _Stage.camera;
      _countdown = 3;
    });
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return _fail('이 기기에는 카메라가 없어요.');
      final camera = CameraController(
        cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        ),
        ResolutionPreset.medium, // 나이대만 보면 되므로 작은 사진이면 충분하다
        enableAudio: false,
      );
      _camera = camera;
      await camera.initialize();
    } on CameraException catch (e) {
      debugPrint('[카메라 오류] ${e.code} ${e.description}');
      await _closeCamera();
      return _fail(
        e.code.toLowerCase().contains('denied')
            ? '카메라 권한을 허용해 주세요.'
            : '카메라를 켜지 못했어요.',
      );
    }
    if (!mounted) return;
    setState(() {});
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        t.cancel();
        _capture();
      }
    });
  }

  Future<void> _capture() async {
    final camera = _camera;
    if (camera == null) return;
    setState(() => _stage = _Stage.checking);
    try {
      final photo = await camera.takePicture();
      final bytes = await photo.readAsBytes();
      // 기기에 사진을 남기지 않는다.
      if (!kIsWeb) File(photo.path).delete().ignore();
      await _closeCamera();
      if (mounted) await _check(bytes);
    } on CameraException catch (e) {
      debugPrint('[카메라 오류] ${e.code} ${e.description}');
      await _closeCamera();
      _fail('사진을 찍지 못했어요.');
    }
  }

  Future<void> _closeCamera() async {
    final camera = _camera;
    _camera = null;
    await camera?.dispose();
  }

  Future<void> _check(Uint8List photo) async {
    final result = await _repository.verifyAge(widget.memberId, photo);
    if (!mounted) return;
    if (result == null) return _fail('서버에 연결하지 못했어요.');
    if (!result.faceFound) return _fail('얼굴이 잘 보이지 않았어요.');
    if (!result.ageVerified) {
      // 크레딧은 출생연도로 센 나이가 55세 이상인 회원만 쌓는다(서버와 같은 기준).
      final birthYear = widget.birthYear ?? AuthRepository.current?.birthYear;
      if (birthYear != null && DateTime.now().year - birthYear < 55) {
        return _fail('크레딧은 55세 이상 회원만 모을 수 있어요.', birthMismatch: true);
      }
      return _fail('적어 주신 생년월일과 얼굴이 맞지 않아 보여요.', birthMismatch: true);
    }
    // 이미 켜 둔 사람에게는 다시 묻지 않는다.
    if (result.recommendVoice &&
        !AppSettingsScope.of(context).voiceGuideEnabled) {
      // 어떤 기능인지 알 수 있게 질문을 소리 내어 읽는다.
      voice.speak('$_voiceQuestion $_voiceDetail');
      setState(() => _stage = _Stage.offer);
    } else {
      _close(true);
    }
  }

  /// 음성 안내 권유에 답했다. 여기까지 왔으면 나이는 확인된 것이다.
  Future<void> _answer(bool turnOn) async {
    final settings = AppSettingsScope.of(context);
    await voice.stop();
    if (turnOn) settings.setVoiceGuideEnabled(true);
    if (mounted) _close(true);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              switch (_stage) {
                _Stage.intro => const _Message(
                  icon: Icons.face_retouching_natural,
                  text: '앞 카메라로 얼굴을 잠깐 비춰 주세요.',
                  detail:
                      '나이가 확인되어야 미션 크레딧을 쌓을 수 있어요.\n'
                      '사진은 확인에만 쓰고 저장하지 않아요.',
                ),
                _Stage.camera => _buildCamera(),
                _Stage.checking => const _Message(text: '확인하고 있어요…'),
                _Stage.offer => const _Message(
                  icon: Icons.volume_up,
                  text: _voiceQuestion,
                  detail: '$_voiceDetail\n설정에서 언제든 끌 수 있어요.',
                ),
                _Stage.failed => _Message(
                  icon: Icons.sentiment_dissatisfied,
                  text: _failMessage,
                  detail: _showEditBirth
                      ? '생년월일을 잘못 적었다면 고칠 수 있어요.\n'
                            '건너뛰면 크레딧은 쌓을 수 없어요.'
                      : '다시 하거나 건너뛸 수 있어요.\n건너뛰면 크레딧은 쌓을 수 없어요.',
                ),
              },
              ..._buildButtons(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildButtons() {
    final (yes, onYes, no, onNo) = switch (_stage) {
      _Stage.intro => ('카메라로 확인하기', _start, '건너뛰기', _skip),
      _Stage.failed => ('다시 하기', _start, '건너뛰기', _skip),
      _Stage.offer => (
        '네, 켜 주세요',
        () => _answer(true),
        '괜찮아요',
        () => _answer(false),
      ),
      _ => (null, null, null, null),
    };
    if (yes == null) return const [];
    return [
      const SizedBox(height: 24),
      ElevatedButton(onPressed: onYes, child: Text(yes)),
      if (_stage == _Stage.failed && _showEditBirth) ...[
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _editBirth,
          child: const Text('생년월일 고치기'),
        ),
      ],
      const SizedBox(height: 12),
      OutlinedButton(onPressed: onNo, child: Text(no!)),
    ];
  }

  bool get _showEditBirth => widget.allowEditBirth && _birthMismatch;

  Widget _buildCamera() {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) {
      return const _Message(text: '카메라를 켜고 있어요…');
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 300),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: CameraPreview(camera),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '화면을 봐 주세요  $_countdown',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ],
    );
  }
}

/// 창 가운데에 보여 주는 안내. [icon]이 없으면 기다리는 동그라미를 돌린다.
class _Message extends StatelessWidget {
  const _Message({required this.text, this.icon, this.detail});

  final String text;
  final IconData? icon;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, size: 72, color: Theme.of(context).colorScheme.primary)
        else
          const Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ),
        const SizedBox(height: 16),
        Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        if (detail != null) ...[
          const SizedBox(height: 10),
          Text(
            detail!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ],
    );
  }
}
