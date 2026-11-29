import 'package:material_ui/material_ui.dart';

import '../../data/auth_repository.dart';
import '../../widgets/kiosk_scaffold.dart';
import '../../widgets/notebook_sheet.dart';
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
  bool _passwordVisible = false;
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

  Widget _field(String label, {required bool password}) {
    const border = OutlineInputBorder(
      borderRadius: NotebookSheet.radius,
      borderSide: BorderSide(color: Color(0xff81859b)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: const TextStyle(
              color: NotebookSheet.navy,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: TextField(
            controller: password ? _pw : _id,
            enabled: !_busy,
            autocorrect: false,
            obscureText: password && !_passwordVisible,
            enableSuggestions: !password,
            textInputAction: password
                ? TextInputAction.done
                : TextInputAction.next,
            onSubmitted: password ? (_) => _login() : null,
            style: const TextStyle(
              fontSize: 20,
              color: NotebookSheet.navy,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              enabledBorder: border,
              border: border,
              focusedBorder: const OutlineInputBorder(
                borderRadius: NotebookSheet.radius,
                borderSide: BorderSide(color: NotebookSheet.blue, width: 2),
              ),
              constraints: const BoxConstraints(minHeight: 56),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              suffixIcon: password
                  ? IconButton(
                      tooltip: _passwordVisible ? '비밀번호 숨기기' : '비밀번호 표시',
                      onPressed: () =>
                          setState(() => _passwordVisible = !_passwordVisible),
                      icon: Icon(
                        _passwordVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '로그인',
      guide: '아이디와 비밀번호를 입력해 주세요.',
      notebook: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field('아이디', password: false),
          const SizedBox(height: 16),
          _field('비밀번호', password: true),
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
              foregroundColor: NotebookSheet.blue,
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _busy ? null : _browse,
            child: const Text('로그인 없이 둘러보기', style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
      bottom: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: NotebookSheet.blue,
          foregroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: NotebookSheet.radius,
          ),
          elevation: 0,
        ),
        onPressed: _busy ? null : _login,
        child: Text(_busy ? '확인하는 중…' : '로그인'),
      ),
    );
  }
}
