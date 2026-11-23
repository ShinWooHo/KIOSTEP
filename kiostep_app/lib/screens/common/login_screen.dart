import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/auth_repository.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'category_screen.dart';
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

  /// 로그인한 회원은 '오늘의 미션'이 있는 첫 화면으로,
  /// 둘러보는 사람은 업종 선택으로 간다.
  void _goNext() {
    final loggedIn = AuthRepository.current != null;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => loggedIn ? const HomeScreen() : const CategoryScreen(),
      ),
      (route) => route.isFirst,
    );
  }

  /// 로그인 없이 둘러보기: 이전에 로그인한 정보가 남지 않게 비운다.
  void _browse() {
    AuthRepository.current = null;
    _goNext();
  }

  Future<void> _login() async {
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
    return KioskScaffold(
      title: '로그인',
      guide: '아이디와 비밀번호를 입력해 주세요.',
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          TextField(
            controller: _id,
            enabled: !_busy,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '아이디'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pw,
            enabled: !_busy,
            obscureText: true,
            onSubmitted: (_) => _login(),
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '비밀번호'),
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
            onPressed: _busy ? null : _browse,
            child: const Text('로그인 없이 둘러보기', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
      bottom: ElevatedButton(
        onPressed: _busy ? null : _login,
        child: Text(_busy ? '확인하는 중…' : '로그인'),
      ),
    );
  }
}
