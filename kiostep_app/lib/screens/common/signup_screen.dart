import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../widgets/kiosk_scaffold.dart';

/// 화면만 있는 회원가입. 입력 항목은 팀 회의 후 확정.
class SignupScreen extends StatelessWidget {
  const SignupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return KioskScaffold(
      title: '회원가입',
      guide: '이름과 아이디, 비밀번호를 정해 주세요.',
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.pagePadding),
        children: const [
          TextField(
            style: TextStyle(fontSize: 22),
            decoration: InputDecoration(labelText: '이름'),
          ),
          SizedBox(height: 16),
          TextField(
            style: TextStyle(fontSize: 22),
            decoration: InputDecoration(labelText: '아이디'),
          ),
          SizedBox(height: 16),
          TextField(
            obscureText: true,
            style: TextStyle(fontSize: 22),
            decoration: InputDecoration(labelText: '비밀번호'),
          ),
          SizedBox(height: 16),
          TextField(
            keyboardType: TextInputType.number,
            style: TextStyle(fontSize: 22),
            decoration: InputDecoration(labelText: '출생연도 (예: 1955)'),
          ),
        ],
      ),
      bottom: Builder(
        builder: (context) => ElevatedButton(
          // TODO(server): 회원가입 API
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('가입하기'),
        ),
      ),
    );
  }
}
