import 'package:material_ui/material_ui.dart';

/// 앱 전체 설정(글씨 크기, 음성 안내 여부)을 한 곳에서 관리합니다.
///
/// 글씨 크기를 바꾸면 main.dart의 MediaQuery textScaler에 반영되어
/// 모든 화면의 글씨가 함께 커지거나 작아집니다.
class AppSettings extends ChangeNotifier {
  AppSettings({bool classicUi = false}) : _classicUi = classicUi {
    classicNow = classicUi;
  }

  /// 지금 쓰는 화면 모양. 위젯 트리 밖(문맥이 없는 곳)에서 읽을 때 쓴다.
  static bool classicNow = false;

  /// 선택 가능한 글씨 크기 단계. (라벨, 배율)
  static const List<(String, double)> textScaleOptions = [
    ('보통', 1.0),
    ('크게', 1.2),
    ('아주 크게', 1.4),
  ];

  double _textScale = 1.2; // 고령층 대상이므로 기본값을 '크게'로 둡니다.

  /// 글씨 크기 단계에 맞춘 화면 전체(버튼·여백·아이콘) 배율.
  /// 글씨를 작게 고를수록 화면 전체도 함께 작아진다. 숫자만 바꿔 조절하면 된다.
  static double uiScaleFor(double textScale) {
    if (textScale <= 1.0) return 0.8; // 보통
    if (textScale <= 1.2) return 0.9; // 크게
    return 1.0; // 아주 크게
  }

  double get uiScale => uiScaleFor(_textScale);

  /// 음성 안내는 꺼 둔 채로 시작한다. 회원가입 때 얼굴로 나이를 확인(F-A01)해
  /// 가입할 때 나이 확인을 통과하면(55세 이상) 켜기를 권하고, 설정에서도 언제든 켤 수 있다.
  bool _voiceGuideEnabled = false;

  /// 음성 안내의 소리 크기(0.0 ~ 1.0)와 말 빠르기(0.2 느리게 ~ 0.7 빠르게).
  /// 고령층을 위해 빠르기는 조금 느린 0.45로 시작한다.
  static const double minVoiceRate = 0.2;
  static const double maxVoiceRate = 0.7;
  double _voiceVolume = 1.0;
  double _voiceRate = 0.45;

  /// 화면 모양. false면 기본(새 화면), true면 어르신께 익숙한 예전 파란 화면.
  /// 회원가입 끝에 "직관적인 화면으로 할까요?"에서 고르고, 설정에서도 바꾼다.
  bool _classicUi;
  bool get classicUi => _classicUi;

  void setClassicUi(bool value) {
    if (_classicUi == value) return;
    _classicUi = value;
    classicNow = value;
    notifyListeners();
  }

  double get textScale => _textScale;
  bool get voiceGuideEnabled => _voiceGuideEnabled;
  double get voiceVolume => _voiceVolume;
  double get voiceRate => _voiceRate;

  void setVoiceVolume(double value) {
    final v = value.clamp(0.0, 1.0).toDouble();
    if (_voiceVolume == v) return;
    _voiceVolume = v;
    notifyListeners();
  }

  void setVoiceRate(double value) {
    final v = value.clamp(minVoiceRate, maxVoiceRate).toDouble();
    if (_voiceRate == v) return;
    _voiceRate = v;
    notifyListeners();
  }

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

  /// 설정이 없는 곳(일부 테스트)에서는 null.
  static AppSettings? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppSettingsScope>()?.notifier;

  static AppSettings of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppSettingsScope>();
    assert(scope != null, 'AppSettingsScope가 위젯 트리에 없습니다.');
    return scope!.notifier!;
  }
}

/// 예전 화면(lib/classic)을 보여 줄지. 바뀌면 화면이 그 자리에서 다시 그려진다.
bool useClassicUi(BuildContext context) =>
    AppSettingsScope.maybeOf(context)?.classicUi ?? AppSettings.classicNow;
