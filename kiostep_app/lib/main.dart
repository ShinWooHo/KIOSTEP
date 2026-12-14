import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_settings.dart';
import 'core/app_theme.dart';
import 'screens/common/start_screen.dart';
import 'widgets/ui_scale.dart';

const _classicUiKey = 'classicUi';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 고른 화면 모양은 앱을 다시 켜도 그대로 둔다.
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {}
  final settings = AppSettings(
    classicUi: prefs?.getBool(_classicUiKey) ?? false,
  );
  settings.addListener(() => prefs?.setBool(_classicUiKey, settings.classicUi));
  runApp(KioStepApp(settings: settings));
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
          final settings = AppSettingsScope.of(context);
          final scale = settings.textScale;
          return MaterialApp(
            title: '키오스텝',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            // 글씨 크기 설정을 앱 전체에 적용하는 한 곳.
            // 글씨와 함께 버튼·여백 등 화면 전체 크기도 UiScale로 맞춘다.
            builder: (context, child) => UiScale(
              scale: settings.uiScale,
              child: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
              ),
            ),
            home: const StartScreen(),
          );
        },
      ),
    );
  }
}
