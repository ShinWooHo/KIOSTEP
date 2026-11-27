import 'package:material_ui/material_ui.dart';

/// 앱 전체 설정(글씨 크기, 음성 안내 여부)을 한 곳에서 관리합니다.
///
/// 글씨 크기를 바꾸면 main.dart의 MediaQuery textScaler에 반영되어
/// 모든 화면의 글씨가 함께 커지거나 작아집니다.
class AppSettings extends ChangeNotifier {
  /// 선택 가능한 글씨 크기 단계. (라벨, 배율)
  static const List<(String, double)> textScaleOptions = [
    ('보통', 1.0),
    ('크게', 1.2),
    ('아주 크게', 1.4),
  ];

  double _textScale = 1.2; // 고령층 대상이므로 기본값을 '크게'로 둡니다.

  /// 음성 안내는 꺼 둔 채로 시작한다. 회원가입 때 얼굴로 나이를 확인(F-A01)해
  /// 쉰 살 이상으로 보이면 켜기를 권하고, 설정에서도 언제든 켤 수 있다.
  bool _voiceGuideEnabled = false;

  double get textScale => _textScale;
  bool get voiceGuideEnabled => _voiceGuideEnabled;

  void setTextScale(double value) {
    if (_textScale == value) return;
    _textScale = value;
    notifyListeners();
  }

  void setVoiceGuideEnabled(bool value) {
    if (_voiceGuideEnabled == value) return;
    _voiceGuideEnabled = value;
    notifyListeners();
  }
}

/// 위젯 트리 어디서든 `AppSettingsScope.of(context)`로 설정에 접근합니다.
class AppSettingsScope extends InheritedNotifier<AppSettings> {
  const AppSettingsScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);

  static AppSettings of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();
    assert(scope != null, 'AppSettingsScope가 위젯 트리에 없습니다.');
    return scope!.notifier!;
  }
}
