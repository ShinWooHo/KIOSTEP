import 'package:material_ui/material_ui.dart';
import 'package:kiostep_app/classic/screens/common/start_screen.dart' as classic;
import 'package:kiostep_app/core/app_settings.dart';

import '../../widgets/notebook_page.dart';
import '../../widgets/notebook_paper.dart';
import '../../widgets/notebook_theme.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 예전 화면을 고른 사람에게는 lib/classic의 같은 화면을 보여 준다.
    if (useClassicUi(context)) return classic.StartScreen();
    return NotebookTheme(
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: NotebookPaper(
                pageId: null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.asset(
                          'assets/brand/mission_note.png',
                          width: 112,
                          height: 112,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Semantics(
                        header: true,
                        child: const NotebookHeading('키오스텝', fontSize: 40),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      label: '키오스크, 천천히 함께 연습해요',
                      child: const ExcludeSemantics(
                        child: DefaultTextStyle(
                          style: TextStyle(
                            fontSize: 19,
                            height: 1.4,
                            color: NotebookPaper.mutedInk,
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 5,
                            children: [Text('키오스크, 천천히'), Text('함께 연습해요')],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                      child: const Text('시작하기'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SignupScreen()),
                      ),
                      child: const Text(
                        '처음이에요 (회원가입)',
                        textAlign: TextAlign.center,
                      ),
                    ),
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
