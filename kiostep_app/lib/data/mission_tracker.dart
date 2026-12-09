/// 미션 중 한 단계의 기록(통계용).
class MissionStepRecord {
  MissionStepRecord(this.name);

  /// 단계 이름(예: 메뉴, 결제, 도착역).
  final String name;

  /// 이 단계 화면이 앞에 보였던 시간을 모두 더한 것(밀리초).
  int durationMs = 0;

  /// 실수(뒤로 가기, 담은 것 빼기, 채점에서 틀린 항목).
  int mistakes = 0;

  /// 화면을 누른 횟수.
  int touches = 0;

  /// 말로 해 본 횟수와 그중 알아들은 횟수.
  int voiceTry = 0;
  int voiceOk = 0;

  Map<String, dynamic> toJson() => {
    'name': name,
    'durationMs': durationMs,
    'mistakeCount': mistakes,
    'touchCount': touches,
    'voiceTry': voiceTry,
    'voiceOk': voiceOk,
  };
}

/// 미션 한 번의 단계별 기록을 모은다.
/// 화면 공통 틀(KioskScaffold)이 화면이 열리고 닫힐 때, 누를 때, 말할 때 알려 준다.
class MissionTracker {
  MissionTracker({DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final DateTime Function() _now;
  bool _on = false;
  final List<MissionStepRecord> _records = [];

  /// 지금 열려 있는 단계 화면들. 맨 뒤가 지금 보이는 화면이다.
  final List<({Object screen, MissionStepRecord record})> _stack = [];

  /// 맨 위 화면이 보이기 시작한 때.
  DateTime? _since;

  /// 미션을 시작할 때.
  void start() {
    _records.clear();
    _stack.clear();
    _since = null;
    _on = true;
  }

  /// 미션이 끝났을 때(완료했거나 도중에 나감).
  void stop() {
    _on = false;
    _records.clear();
    _stack.clear();
    _since = null;
  }

  /// 단계 화면이 열렸다.
  void enter(Object screen, String name) {
    if (!_on) return;
    _pause();
    _stack.add((screen: screen, record: _record(name)));
    _since = _now();
  }

  /// 단계 화면이 닫혔다. 보이던 화면이 닫히면 뒤로 간 것이라 실수로 센다.
  void leave(Object screen) {
    if (!_on) return;
    final i = _stack.lastIndexWhere((v) => identical(v.screen, screen));
    if (i < 0) return;
    if (i < _stack.length - 1) {
      _stack.removeAt(i); // 뒤에 깔린 화면이 닫힘
      return;
    }
    _pause();
    _stack.removeLast().record.mistakes++;
    _since = _stack.isEmpty ? null : _now();
  }

  /// 실수했다. 직접 고르거나 담은 것을 취소하거나 다른 것으로 바꿨을 때 부른다.
  /// (앱이 미리 정해 둔 값을 바꾸는 것, +/−로 숫자를 맞추는 것, 말을 못 알아들은 것은 실수가 아니다.)
  /// [name]이 있으면 그 단계에, 없으면 지금 보이는 단계에 센다.
  /// 미션 성공·실패는 바꾸지 않고, 단계별 기록에 실수로만 남는다.
  void mistake([String? name]) {
    if (!_on) return;
    if (name != null) {
      _record(name).mistakes++;
    } else if (_stack.isNotEmpty) {
      _stack.last.record.mistakes++;
    }
  }

  /// 화면을 눌렀다.
  void touch(Object screen) => _find(screen)?.touches++;

  /// 말로 해 봤다. [ok]는 화면이 알아들었는지.
  /// 알아듣고 다음 화면으로 넘어간 뒤에 불려도 말한 화면의 단계로 센다.
  void voice(Object screen, {required bool ok}) {
    final r = _find(screen);
    if (r == null) return;
    r.voiceTry++;
    if (ok) r.voiceOk++;
  }

  /// 채점할 때 부른다. 지금 화면까지 시간을 더해서 기록을 돌려주고, 그 뒤로는 세지 않는다.
  /// [wrongSteps]는 채점에서 틀린 항목이 나온 단계들로, 그 단계의 실수로 더한다.
  List<MissionStepRecord> finish({List<String> wrongSteps = const []}) {
    if (!_on) return const [];
    _pause();
    for (final name in wrongSteps) {
      _record(name).mistakes++;
    }
    _on = false;
    return List.unmodifiable(_records);
  }

  /// [screen]의 단계 기록. 열려 있지 않거나 기록 중이 아니면 null.
  MissionStepRecord? _find(Object screen) {
    if (!_on) return null;
    for (final v in _stack.reversed) {
      if (identical(v.screen, screen)) return v.record;
    }
    return null;
  }

  /// 맨 위 화면에 지금까지 보인 시간을 더한다.
  void _pause() {
    final since = _since;
    if (since != null && _stack.isNotEmpty) {
      _stack.last.record.durationMs += _now().difference(since).inMilliseconds;
    }
    _since = null;
  }

  /// 이름이 같은 단계는 한 줄로 모은다(갔다가 돌아와도 이어서 센다).
  MissionStepRecord _record(String name) {
    for (final r in _records) {
      if (r.name == name) return r;
    }
    final r = MissionStepRecord(name);
    _records.add(r);
    return r;
  }
}

/// 앱 전체에서 쓰는 미션 기록 장치. 미션을 시작/끝낼 때 [startMission]/[endMission]이 켜고 끈다.
final MissionTracker missionTracker = MissionTracker();