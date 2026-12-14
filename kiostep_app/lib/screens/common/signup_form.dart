import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';

import '../../data/auth_repository.dart';
import '../../data/face_repository.dart';
import '../../widgets/notebook_theme.dart';
import '../../widgets/start_preferences.dart';
import 'face_check_dialog.dart';
import 'home_screen.dart';

/// F-M01 회원가입 칸과 가입 순서. 새 화면과 예전 화면(lib/classic)이 함께 쓴다.
///
/// 이름, 아이디, 비밀번호(두 번), 주민등록번호 앞자리(생년월일 6자리)를 받는다.
/// 가입하면 곧바로 얼굴이 생년월일과 맞는지 확인한다(F-A01). 맞지 않으면
/// 다시 찍기 / 건너뛰기 말고도 '생년월일 고치기'로 이 칸에 돌아올 수 있다.
/// 이때 회원은 이미 만들어졌으므로, 다시 누르면 생년월일만 고치고 얼굴을 다시 확인한다.
mixin SignupForm<T extends StatefulWidget> on State<T> {
  /// 테스트에서 가짜 서버와 카메라를 넣는 자리.
  AuthRepository? get injectedRepository;
  FaceRepository? get faceRepository;
  Future<Uint8List> Function()? get takePhoto;

  /// 글 칸 하나. 새 화면과 예전 화면이 저마다의 칸 모양을 쓴다.
  Widget signupTextField({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    bool password = false,
    TextInputType? keyboardType,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
    ValueChanged<String>? onChanged,
  });

  late final AuthRepository _repository =
      injectedRepository ?? AuthRepository();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _pw = TextEditingController();
  final _pwConfirm = TextEditingController();
  final _birth = TextEditingController();

  bool _busy = false;
  String? _error;
  int _checkVersion = 0;
  bool _checking = false;
  bool? _available;
  String? _idMessage;

  /// 이미 가입한 회원. 얼굴 확인에서 '생년월일 고치기'로 돌아왔을 때만 있다.
  Member? _created;

  bool get signupBusy => _busy || _checking;

  /// 아래 큰 단추의 글자.
  String get signupButtonText => _busy
      ? (_created == null ? '가입하는 중…' : '확인하는 중…')
      : (_created == null ? '가입하기' : '얼굴 다시 확인하기');

  static const signupGuide = '이름과 아이디, 비밀번호, 주민등록번호 앞자리를 적어 주세요.';

  void _idChanged(String _) {
    setState(() {
      _checkVersion++;
      _checking = false;
      _available = null;
      _idMessage = null;
      _error = null;
    });
  }

  Future<void> _checkId() async {
    if (_busy || _checking) return;
    final id = _id.text.trim();
    if (id.length < 4 || id.length > 30) {
      setState(() => _idMessage = '아이디는 4~30자로 정해 주세요.');
      return;
    }
    final version = ++_checkVersion;
    setState(() {
      _checking = true;
      _idMessage = null;
      _error = null;
    });
    try {
      final available = await _repository.isLoginIdAvailable(id);
      if (!mounted || version != _checkVersion) return;
      setState(() {
        _available = available;
        _idMessage = available ? '사용할 수 있는 아이디예요.' : '이미 사용 중인 아이디예요.';
      });
    } on AuthException catch (e) {
      if (!mounted || version != _checkVersion) return;
      setState(() {
        _available = null;
        _idMessage = e.message;
      });
    } finally {
      if (mounted && version == _checkVersion) {
        setState(() => _checking = false);
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    _pw.dispose();
    _pwConfirm.dispose();
    _birth.dispose();
    super.dispose();
  }

  /// 입력값 확인. 문제가 있으면 안내문, 없으면 null. (서버 규칙과 같게 맞춤)
  String? _validate(String name, String id, String pw, String pwConfirm, String birth) {
    if (name.isEmpty) return '이름을 입력해 주세요.';
    if (id.length < 4 || id.length > 30) return '아이디는 4~30자로 정해 주세요.';
    if (_available == false) return '이미 사용 중인 아이디예요. 다른 아이디를 입력해 주세요.';
    if (pw.length < 4) return '비밀번호는 4자 이상으로 정해 주세요.';
    if (pwConfirm.isEmpty) return '비밀번호 확인 칸에 비밀번호를 한 번 더 적어 주세요.';
    if (pw != pwConfirm) return '비밀번호와 비밀번호 확인이 달라요. 다시 적어 주세요.';
    if (birth.isEmpty) return '주민등록번호 앞자리 6자리를 입력해 주세요. (예: 550312)';
    if (parseBirthDigits(birth) == null) {
      return '주민등록번호 앞자리를 다시 확인해 주세요. (예: 1955년 3월 12일 → 550312)';
    }
    return null;
  }

  Future<void> submitSignup() async {
    if (_busy || _checking) return;
    final name = _name.text.trim();
    final birth = _birth.text.trim();
    final created = _created;

    final problem = created != null
        ? (parseBirthDigits(birth) == null
              ? '주민등록번호 앞자리를 다시 확인해 주세요. (예: 1955년 3월 12일 → 550312)'
              : null)
        : _validate(name, _id.text.trim(), _pw.text, _pwConfirm.text, birth);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final birthDate = parseBirthDigits(birth)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final Member member;
      if (created == null) {
        member = await _repository.signup(
          loginId: _id.text.trim(),
          password: _pw.text,
          name: name,
          birthDate: birthDate,
        );
      } else if (created.birth6 != birth) {
        // '생년월일 고치기'로 돌아와 고쳤다. 회원은 그대로 두고 생년월일만 바꾼다.
        member = await _repository.changeBirthDate(created.memberId, birthDate);
      } else {
        member = created;
      }
      _created = member;
      if (!mounted) return;
      final outcome = await showFaceCheckOutcome(
        context,
        memberId: member.memberId,
        birthYear: birthDate.year,
        allowEditBirth: true,
        repository: faceRepository,
        takePhoto: takePhoto,
      );
      if (!mounted) return;
      if (outcome == FaceCheckOutcome.editBirth) {
        // 아이디·비밀번호는 이미 정해졌으니 생년월일 칸만 고칠 수 있게 둔다.
        setState(() {
          _busy = false;
          _error = '생년월일을 고친 뒤 아래 [얼굴 다시 확인하기]를 눌러 주세요.';
        });
        return;
      }
      await _finish(member, name, outcome == FaceCheckOutcome.verified);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
        if (e.statusCode == 409) {
          _available = false;
          _idMessage = '이미 사용 중인 아이디예요.';
        }
      });
    }
  }

  Future<void> _finish(Member member, String name, bool verified) async {
    // 본인 확인을 통과한 사람에게만 화면 모양(새 화면 / 직관적인 화면)을 묻는다.
    // 소리 안내는 얼굴 확인 창에서 이미 물었다. 통과하지 못했으면 묻지 않고 새 화면으로 시작한다.
    if (verified) {
      await askStartPreferences(context);
      if (!mounted) return;
    }
    // 가입한 회원으로 바로 로그인해 둔다. 다시 아이디와 비밀번호를 적지 않아도 된다.
    AuthRepository.current = verified ? member.withAgeVerified() : member;
    final credit = verified
        ? '나이가 확인되어 미션을 깨면 크레딧이 쌓여요.'
        : '얼굴 인식이 되지 않아서 크레딧은 쌓을 수 없어요.';
    await showNotebookDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('가입이 끝났어요'),
        content: Text(
          '$name 님, 환영합니다.\n$credit\n바로 시작할게요.',
          style: const TextStyle(fontSize: 20),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
    );
    if (!mounted) return;
    // 로그인했을 때와 같이, 오늘의 미션이 있는 첫 화면으로 간다.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => route.isFirst,
    );
  }

  /// 회원가입 칸들. 화면마다 감싸는 모양만 다르다.
  List<Widget> signupFields(BuildContext context) {
    // 가입한 뒤 '생년월일 고치기'로 돌아왔으면 생년월일 칸만 고칠 수 있다.
    final locked = _busy || _created != null;
    return [
      signupTextField(label: '이름', controller: _name, enabled: !locked),
      const SizedBox(height: 16),
      signupTextField(
        label: '아이디 (4~30자)',
        controller: _id,
        enabled: !locked,
        onChanged: _idChanged,
      ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton(
          onPressed: _checking || locked ? null : _checkId,
          child: Text(_checking ? '확인 중…' : '아이디 중복확인'),
        ),
      ),
      if (_idMessage != null)
        Semantics(liveRegion: true, child: Text(_idMessage!)),
      const SizedBox(height: 16),
      signupTextField(
        label: '비밀번호 (4자 이상)',
        controller: _pw,
        enabled: !locked,
        password: true,
      ),
      const SizedBox(height: 16),
      signupTextField(
        label: '비밀번호 확인',
        controller: _pwConfirm,
        enabled: !locked,
        password: true,
      ),
      const SizedBox(height: 16),
      signupTextField(
        label: '주민등록번호 앞자리 (예: 550312)',
        controller: _birth,
        enabled: !_busy,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => submitSignup(),
      ),
      if (_error != null) ...[
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            _error!,
            style: TextStyle(
              fontSize: 20,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ),
      ],
    ];
  }
}
