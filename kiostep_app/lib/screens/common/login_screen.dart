import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../widgets/kiosk_scaffold.dart';
import 'category_screen.dart';

/// 화면만 있는 로그인. 실제 인증(JWT)은 서버 연동 때 붙입니다.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _id = TextEditingController();
  final _pw = TextEditingController();

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  void _goNext() {
    // TODO(server): 로그인 API 호출 후 토큰 저장
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CategoryScreen()),
      (route) => route.isFirst,
    );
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
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '아이디'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pw,
            obscureText: true,
            style: const TextStyle(fontSize: 22),
            decoration: const InputDecoration(labelText: '비밀번호'),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: _goNext,
            child: const Text('로그인 없이 둘러보기',
                style: TextStyle(fontSize: 20)),
          ),
        ],
      ),
      bottom: ElevatedButton(onPressed: _goNext, child: const Text('로그인')),
    );
  }
}
