import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/screens/common/login_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../../data/auth_repository.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_theme.dart';
import '../../widgets/notebook_text_field.dart';
import 'home_screen.dart';

/// F-M02 로그인. 서버에서 아이디·비밀번호를 확인한다.
/// (JWT 토큰 저장은 아직 없어서 앱을 다시 켜면 다시 로그인해야 한다.)
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _repository = AuthRepository();
  final _id = TextEditingController();
  final _pw = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  /// 로그인한 회원도, 로그인 없이 둘러보는 사람도 '오늘의 미션'이 있는 같은 첫 화면으로 간다.
  /// 둘러보는 사람은 그 화면에서 크레딧샵·미션 기록을 누르면 로그인을 권한다.
  void _goNext() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => route.isFirst,
    );
  }

  /// 로그인 없이 둘러보기: 이전에 로그인한 정보가 남지 않게 비운다.
  void _browse() {
    AuthRepository.current = null;
    _goNext();
  }

  Future<void> _login() async {
    if (_busy) return;
    final id = _id.text.trim();
    final pw = _pw.text;
    if (id.isEmpty || pw.isEmpty) {
      setState(() => _error = '아이디와 비밀번호를 모두 입력해 주세요.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.login(loginId: id, password: pw);
      if (!mounted) return;
      _goNext();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.LoginScreen();
    return NotebookTheme(
      child: KioskScaffold(
        title: '로그인',
        guide: '아이디와 비밀번호를 입력해 주세요.',
        notebook: true,
        // 글을 적는 화면이라 종이의 구멍과 밑줄 꾸밈은 뺀다.
        notebookPlain: true,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NotebookTextField(label: '아이디', controller: _id, enabled: !_busy),
            const SizedBox(height: 16),
            NotebookTextField(
              label: '비밀번호',
              controller: _pw,
              enabled: !_busy,
              password: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _login(),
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
            const SizedBox(height: 24),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _busy ? null : _browse,
              child: const Text('로그인 없이 둘러보기', style: TextStyle(fontSize: 20)),
            ),
          ],
        ),
        bottom: ElevatedButton(
          onPressed: _busy ? null : _login,
          child: Text(_busy ? '확인하는 중…' : '로그인'),
        ),
      ),
    );
  }
}
