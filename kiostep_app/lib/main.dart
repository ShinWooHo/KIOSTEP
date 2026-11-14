import 'package:material_ui/material_ui.dart';

import 'core/app_settings.dart';
import 'core/app_theme.dart';
import 'screens/common/start_screen.dart';

void main() {
  runApp(KioStepApp(settings: AppSettings()));
}

class KioStepApp extends StatelessWidget {
  const KioStepApp({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return AppSettingsScope(
      settings: settings,
      child: Builder(
        builder: (context) {
          final scale = AppSettingsScope.of(context).textScale;
          return MaterialApp(
            title: '키오스텝',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            // 글씨 크기 설정을 앱 전체에 적용하는 한 곳.
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const StartScreen(),
          );
        },
      ),
    );
  }
}
