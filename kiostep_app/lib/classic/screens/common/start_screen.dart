import 'package:material_ui/material_ui.dart';
// 다음 화면은 설정을 보고 모양을 고르는 화면으로 연다(직관적인 화면을 끄면 바로 새 화면이 되게).
import 'package:kiostep_app/screens/common/login_screen.dart' as screens;
import 'package:kiostep_app/screens/common/signup_screen.dart' as screens;

import 'package:kiostep_app/core/app_theme.dart';


class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: bounds.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.pagePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      Image.asset(
                        'assets/brand/mission_note.png',
                        width: 120,
                        height: 120,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        child: Text(
                          '키오스텝',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: 44,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        label: '키오스크, 천천히 함께 연습해요',
                        excludeSemantics: true,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 7,
                          children: [
                            Text(
                              '키오스크, 천천히',
                              style: theme.textTheme.titleLarge,
                            ),
                            Text('함께 연습해요', style: theme.textTheme.titleLarge),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const screens.LoginScreen(),
                          ),
                        ),
                        child: const Text('시작하기'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const screens.SignupScreen(),
                          ),
                        ),
                        child: const Text(
                          '처음이에요 (회원가입)',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
