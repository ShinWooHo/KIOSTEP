import 'package:material_ui/material_ui.dart';

import '../../widgets/notebook_sheet.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(borderRadius: NotebookSheet.radius);
    const label = TextStyle(fontSize: 20, fontWeight: FontWeight.w700);
    return Scaffold(
      backgroundColor: NotebookSheet.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                  sliver: SliverFillRemaining(
                    hasScrollBody: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/brand/mission_note.png',
                                    width: 132,
                                    height: 132,
                                    excludeFromSemantics: true,
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    '키오스텝',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 44,
                                      height: 1.15,
                                      letterSpacing: -1.8,
                                      fontWeight: FontWeight.w800,
                                      color: NotebookSheet.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const NotebookUnderline(),
                                  const SizedBox(height: 22),
                                  Semantics(
                                    label: '키오스크, 천천히 함께 연습해요',
                                    child: const ExcludeSemantics(
                                      child: DefaultTextStyle(
                                        style: TextStyle(
                                          fontSize: 19,
                                          height: 1.5,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xff485370),
                                        ),
                                        child: Wrap(
                                          alignment: WrapAlignment.center,
                                          spacing: 5,
                                          children: [
                                            Text('키오스크, 천천히'),
                                            Text('함께 연습해요'),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: NotebookSheet.blue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: shape,
                            minimumSize: const Size.fromHeight(64),
                            textStyle: label,
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          ),
                          child: const Text('시작하기'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: NotebookSheet.blue,
                            shape: shape,
                            side: const BorderSide(
                              color: NotebookSheet.blue,
                              width: 1.5,
                            ),
                            minimumSize: const Size.fromHeight(64),
                            textStyle: label,
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SignupScreen(),
                            ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
