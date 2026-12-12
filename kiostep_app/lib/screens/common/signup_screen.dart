import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';
import '../../widgets/start_preferences.dart';
import 'package:kiostep_app/classic/screens/common/signup_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../../data/auth_repository.dart';
import '../../data/face_repository.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_theme.dart';
import '../../widgets/notebook_text_field.dart';
import 'face_check_dialog.dart';
import 'home_screen.dart';

/// F-M01 회원가입. 서버(DB)에 회원을 저장한다.
///
/// 가입하면 곧바로 작은 창을 띄워 얼굴이 출생연도와 맞는지 확인한다(F-A01).
/// 확인되지 않아도 가입은 되지만 크레딧은 쌓을 수 없고, 그렇다고 알려 준다.
/// 가입이 끝나면 따로 로그인하지 않고 그 회원으로 첫 화면에 들어간다.
class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    this.repository,
    this.faceRepository,
    this.takePhoto,
  });

  /// 테스트에서 가짜 서버와 카메라를 넣는 자리.
  final AuthRepository? repository;
  final FaceRepository? faceRepository;
  final Future<Uint8List> Function()? takePhoto;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late final AuthRepository _repository = widget.repository ?? AuthRepository();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _pw = TextEditingController();
  final _birthYear = TextEditingController();

  bool _busy = false;
  String? _error;
  int _checkVersion = 0;
  bool _checking = false;
  bool? _available;
  String? _idMessage;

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
    _birthYear.dispose();
    super.dispose();
  }

  /// 입력값 확인. 문제가 있으면 안내문, 없으면 null. (서버 규칙과 같게 맞춤)
  String? _validate(String name, String id, String pw, String birthYear) {
    if (name.isEmpty) return '이름을 입력해 주세요.';
    if (id.length < 4 || id.length > 30) return '아이디는 4~30자로 정해 주세요.';
    if (_available == false) return '이미 사용 중인 아이디예요. 다른 아이디를 입력해 주세요.';
    if (pw.length < 4) return '비밀번호는 4자 이상으로 정해 주세요.';
    if (birthYear.isEmpty) return '출생연도를 입력해 주세요. (예: 1955)';
    final year = int.tryParse(birthYear);
    if (year == null || year < 1900 || year > DateTime.now().year) {
      return '출생연도를 다시 확인해 주세요. (예: 1955)';
    }
    return null;
  }

  Future<void> _signup() async {
    if (_busy || _checking) return;
    final name = _name.text.trim();
    final id = _id.text.trim();
    final pw = _pw.text;
    final birthYear = _birthYear.text.trim();

    final problem = _validate(name, id, pw, birthYear);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final member = await _repository.signup(
        loginId: id,
        password: pw,
        name: name,
        birthYear: int.parse(birthYear),
      );
      if (!mounted) return;
      final verified = await showFaceCheckDialog(
        context,
        memberId: member.memberId,
        birthYear: int.parse(birthYear),
        repository: widget.faceRepository,
        takePhoto: widget.takePhoto,
      );
      if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.SignupScreen(repository: widget.repository, faceRepository: widget.faceRepository, takePhoto: widget.takePhoto);
    return NotebookTheme(
      child: KioskScaffold(
        title: '회원가입',
        guide: '이름과 아이디, 비밀번호, 출생연도를 적어 주세요.',
        // 로그인 화면과 같은 흰 종이 모양. 글을 적는 화면이라 구멍과 밑줄 꾸밈은 뺀다.
        notebook: true,
        notebookPlain: true,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NotebookTextField(label: '이름', controller: _name, enabled: !_busy),
            const SizedBox(height: 16),
            NotebookTextField(
              label: '아이디 (4~30자)',
              controller: _id,
              enabled: !_busy,
              onChanged: _idChanged,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: _checking || _busy ? null : _checkId,
                child: Text(_checking ? '확인 중…' : '아이디 중복확인'),
              ),
            ),
            if (_idMessage != null)
              Semantics(liveRegion: true, child: Text(_idMessage!)),
            const SizedBox(height: 16),
            NotebookTextField(
              label: '비밀번호 (4자 이상)',
              controller: _pw,
              enabled: !_busy,
              password: true,
            ),
            const SizedBox(height: 16),
            NotebookTextField(
              label: '출생연도 (예: 1955)',
              controller: _birthYear,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _signup(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(
                  fontSize: 20,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
        bottom: ElevatedButton(
          onPressed: _busy || _checking ? null : _signup,
          child: Text(_busy ? '가입하는 중…' : '가입하기'),
        ),
      ),
    );
  }
}
