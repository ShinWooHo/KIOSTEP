import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../data/auth_repository.dart';
import '../../widgets/kiosk_scaffold.dart';

/// F-M01 회원가입. 서버(DB)에 회원을 저장한다. 출생연도는 선택.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _repository = AuthRepository();
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _pw = TextEditingController();
  final _birthYear = TextEditingController();

  bool _busy = false;
  String? _error;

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
    if (id.length < 4) return '아이디는 4자 이상으로 정해 주세요.';
    if (pw.length < 4) return '비밀번호는 4자 이상으로 정해 주세요.';
    if (birthYear.isNotEmpty) {
      final year = int.tryParse(birthYear);
      if (year == null || year < 1900 || year > DateTime.now().year) {
        return '출생연도를 다시 확인해 주세요. (예: 1955)';
      }
    }
    return null;
  }

  Future<void> _signup() async {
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
      await _repository.signup(
        loginId: id,
        password: pw,
        name: name,
        birthYear: birthYear.isEmpty ? null : int.parse(birthYear),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('가입이 끝났어요'),
          content: Text('$name 님, 환영합니다.\n이제 "시작하기"를 눌러 로그인해 주세요.',
              style: const TextStyle(fontSize: 20)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('확인', style: TextStyle(fontSize: 20)),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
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
      title: '회원가입',
      guide: '이름과 아이디, 비밀번호를 정해 주세요.',
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: [
          TextField(
            controller: _name,
            enabled: !_busy,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '이름'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _id,
            enabled: !_busy,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '아이디 (4자 이상)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pw,
            enabled: !_busy,
            obscureText: true,
            textInputAction: TextInputAction.next,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '비밀번호 (4자 이상)'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _birthYear,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 22),
            decoration:
                const InputDecoration(labelText: '출생연도 (선택, 예: 1955)'),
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
        onPressed: _busy ? null : _signup,
        child: Text(_busy ? '가입하는 중…' : '가입하기'),
      ),
    );
  }
}
