import 'package:material_ui/material_ui.dart';

import '../../core/tap_voice.dart';
import '../../core/voice_match.dart';
import '../../data/mission_tracker.dart';
import '../../data/models.dart';
import '../../data/train_kiosk_layout.dart';
import '../../data/train_repository.dart';
import 'train_date_screen.dart';
import 'train_kiosk.dart';

/// 첫 글자 단추와 읽는 이름. 이 순서대로 단추를 놓는다.
const Map<String, String> _keyNames = {
  'ㄱ': '기역', 'ㄴ': '니은', 'ㄷ': '디귿', 'ㄹ': '리을', 'ㅁ': '미음',
  'ㅂ': '비읍', 'ㅅ': '시옷', 'ㅇ': '이응', 'ㅈ': '지읒', 'ㅊ': '치읓',
  'ㅋ': '키읔', 'ㅌ': '티읕', 'ㅍ': '피읖', 'ㅎ': '히읗',
};

const List<String> _cho = [
  'ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ',
  'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
];
const Map<String, String> _baseCho = {
  'ㄲ': 'ㄱ', 'ㄸ': 'ㄷ', 'ㅃ': 'ㅂ', 'ㅆ': 'ㅅ', 'ㅉ': 'ㅈ',
};

/// 역 이름 첫 글자의 자음. 된소리는 예사소리로 묶는다(ㄲ → ㄱ).
String _initialOf(String name) {
  if (name.isEmpty) return '';
  final code = name.codeUnitAt(0) - 0xAC00;
  if (code < 0 || code > 11171) return '';
  final c = _cho[code ~/ 588];
  return _baseCho[c] ?? c;
}

/// 역 단추 높이와 간격.
const double _cell = 58;
const double _gap = 10;

/// 찾기 단추를 왼쪽에 둘 때 그 칸의 너비.
const double _sideWidth = 116;

/// 기차 키오스크 1단계: 도착역 고르기.
/// 주요 역 / 가나다로 찾기 두 가지 방법으로 찾고, 쪽을 넘겨 본다.
/// 찾기 단추는 화면 구성에 따라 위(가로) 또는 왼쪽(세로)에 놓이고,
/// 역 단추는 격자(가운데 글씨) 또는 목록(왼쪽 글씨)으로 나온다.
class ArrivalScreen extends StatefulWidget {
  const ArrivalScreen({super.key, required this.draft});

  final TrainBookingDraft draft;

  @override
  State<ArrivalScreen> createState() => _ArrivalScreenState();
}

class _ArrivalScreenState extends State<ArrivalScreen> {
  /// 갈 수 있는 역(출발역은 빼고, 주요 역 먼저). 불러오는 중이면 null.
  List<Station>? _all;
  bool _ganada = false;
  String _key = 'ㄱ';
  int _page = 0;

  /// 마지막으로 그린 쪽 정보. 말로 쪽을 넘기거나 역을 찾을 때 쓴다.
  int _perPage = 12;
  int _pageCount = 1;

  TrainBookingDraft get _draft => widget.draft;

  bool get _side => _draft.layout.stationNav == StationNav.side;
  bool get _listStyle => _draft.layout.stationStyle == StationDisplay.list;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stations = await trainRepository.fetchStations();
    if (!mounted) return;
    final from = _draft.departure?.id;
    final list = stations.where((s) => s.id != from).toList();
    setState(() {
      _all = [
        ...list.where((s) => s.isMajor),
        ...list.where((s) => !s.isMajor),
      ];
    });
  }

  /// 역이 하나라도 있는 첫 글자들.
  Set<String> get _usedKeys => {
    for (final s in _all ?? const <Station>[]) _initialOf(s.name),
  };

  /// 지금 탭에서 보여 줄 역 전체.
  List<Station> get _list {
    final all = _all ?? const <Station>[];
    if (!_ganada) return all;
    return all.where((s) => _initialOf(s.name) == _key).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  void _showMajor() {
    sayChoice(context, '주요 역');
    setState(() {
      _ganada = false;
      _page = 0;
    });
  }

  void _showGanada() {
    sayChoice(context, '가나다로 찾기');
    setState(() {
      _ganada = true;
      _page = 0;
      final used = _usedKeys;
      if (!used.contains(_key)) {
        _key = _keyNames.keys.firstWhere(used.contains, orElse: () => 'ㄱ');
      }
    });
  }

  void _pickKey(String k) {
    sayChoice(context, _keyNames[k]!);
    setState(() {
      _ganada = true;
      _key = k;
      _page = 0;
    });
  }

  /// 역을 고른다. 말로 골랐으면([reveal]) 그 역이 보이는 쪽으로 넘긴다.
  void _pickStation(Station s, {bool reveal = false}) {
    sayChoice(context, s.name);
    // 고른 역을 다른 역으로 바꾸면 실수로 센다.
    final before = _draft.arrival;
    if (before != null && before.id != s.id) missionTracker.mistake();
    setState(() {
      _draft.arrival = s;
      if (reveal) {
        if (_ganada) _key = _initialOf(s.name);
        _page = _list.indexOf(s) ~/ _perPage;
      }
    });
  }

  void _turnPage(int to) {
    sayPageTurn(context, _page, to);
    setState(() => _page = to);
  }

  /// 다음 화면: 날짜 고르기.
  void _goNext() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TrainDateScreen(draft: _draft),
    ));
  }

  /// 말로 고르기. "다음 역"처럼 쪽 넘기는 말을 먼저 본다.
  Future<bool> _onVoice(String heard) async {
    final all = _all;
    if (all == null) return false;
    final to = pageFromVoice(heard, _page, _pageCount);
    if (to != null) {
      _turnPage(to);
      return true;
    }
    final s = VoiceMatch.station(heard, all);
    if (s != null) {
      _pickStation(s, reveal: true);
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['가나다'])) {
      _showGanada();
      return true;
    }
    if (VoiceMatch.hasAny(heard, ['주요'])) {
      _showMajor();
      return true;
    }
    final used = _usedKeys;
    for (final e in _keyNames.entries) {
      if (used.contains(e.key) && VoiceMatch.hasAny(heard, [e.value])) {
        _pickKey(e.key);
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final arrival = _draft.arrival;
    return TrainKioskScaffold(
      guide: '어디까지 가시나요? 도착역을 눌러 주세요.',
      step: 1,
      summary: trainSummary(_draft, 1),
      layout: _draft.layout,
      onVoice: _onVoice,
      onConfirm: arrival == null ? null : _goNext,
      bottom: TrainConfirmButton(
        label: arrival == null ? '' : '${arrival.name}역으로 · 확인',
        waitingLabel: '도착역을 골라 주세요',
        onPressed: arrival == null ? null : _goNext,
      ),
      body: _all == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.fromLTRB(15, 12, 15, 12),
        child: _side
            ? LayoutBuilder(builder: _stationArea)
            : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _tabs(),
            const SizedBox(height: _gap),
            if (_ganada) ...[
              _keyPad(),
              const SizedBox(height: _gap),
            ],
            Expanded(child: LayoutBuilder(builder: _stationArea)),
          ],
        ),
      ),
    );
  }

  /// [주요 역] [가나다로 찾기]
  Widget _tabs() {
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: TrainChoiceButton(
              label: '주요 역',
              selected: !_ganada,
              height: 50,
              fontSize: 19,
              onPressed: _showMajor,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: TrainChoiceButton(
              label: '가나다로 찾기',
              selected: _ganada,
              height: 50,
              fontSize: 19,
              onPressed: _showGanada,
            ),
          ),
        ),
      ],
    );
  }

  /// ㄱ~ㅎ 단추 2줄(7개씩). 그 글자로 시작하는 역이 없으면 회색.
  Widget _keyPad() {
    final used = _usedKeys;
    final keys = _keyNames.keys.toList();
    return Column(
      children: [
        for (var r = 0; r < 2; r++)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 6),
            child: Row(
              children: [
                for (final k in keys.sublist(r * 7, r * 7 + 7))
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: TrainChoiceButton(
                        label: k,
                        selected: k == _key,
                        height: 44,
                        onPressed: used.contains(k) ? () => _pickKey(k) : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// 왼쪽 찾기 칸: [주요 역] [가나다 찾기] 아래에 ㄱ~ㅎ 단추(2개씩 7줄).
  /// 그 글자로 시작하는 역이 없으면 회색. 화면이 낮으면 내려서 본다.
  Widget _sidePanel() {
    final used = _usedKeys;
    final keys = _keyNames.keys.toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TrainChoiceButton(
            label: '주요 역',
            selected: !_ganada,
            height: 50,
            fontSize: 19,
            onPressed: _showMajor,
          ),
          const SizedBox(height: 6),
          TrainChoiceButton(
            label: '가나다 찾기',
            selected: _ganada,
            height: 50,
            fontSize: 19,
            onPressed: _showGanada,
          ),
          const SizedBox(height: _gap),
          for (var r = 0; r < keys.length ~/ 2; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  for (final k in keys.sublist(r * 2, r * 2 + 2)) ...[
                    if (k != keys[r * 2]) const SizedBox(width: 6),
                    Expanded(
                      child: TrainChoiceButton(
                        label: k,
                        selected: _ganada && k == _key,
                        height: 44,
                        onPressed: used.contains(k) ? () => _pickKey(k) : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// 역 단추 칸 + 쪽 넘기기. 남은 높이에 들어가는 만큼만 그린다
  /// (격자는 최대 4줄, 목록은 최대 6줄). 찾기 단추가 왼쪽이면 그 옆에 놓는다.
  Widget _stationArea(BuildContext context, BoxConstraints box) {
    const pagerSpace = 62.0; // 쪽 넘기기 단추 52 + 간격 10
    final cols = (_listStyle ? 1 : 2) + (_side ? 0 : 1);
    final rows = ((box.maxHeight - pagerSpace + _gap) / (_cell + _gap))
        .floor()
        .clamp(1, _listStyle ? 6 : 4);
    final list = _list;
    _perPage = rows * cols;
    _pageCount = list.isEmpty ? 1 : (list.length + _perPage - 1) ~/ _perPage;
    // 줄 수가 줄어 쪽 수가 줄었으면 마지막 쪽으로 당긴다.
    if (_page >= _pageCount) _page = _pageCount - 1;
    final shown = list.skip(_page * _perPage).take(_perPage).toList();
    final grid = Column(
      children: [
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: _gap),
            child: SizedBox(
              height: _cell,
              child: Row(
                children: [
                  for (var c = 0; c < cols; c++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: r * cols + c < shown.length
                            ? _stationButton(shown[r * cols + c])
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
    return Column(
      children: [
        Expanded(
          child: _side
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: _sideWidth, child: _sidePanel()),
                    Expanded(child: grid),
                  ],
                )
              : grid,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: TrainPager(
            page: _page,
            pageCount: _pageCount,
            unit: '역',
            onChanged: (p) => setState(() => _page = p),
          ),
        ),
      ],
    );
  }

  Widget _stationButton(Station s) {
    return TrainChoiceButton(
      label: s.name,
      selected: s.id == _draft.arrival?.id,
      icon: _listStyle ? Icons.place : null,
      onPressed: () => _pickStation(s),
    );
  }
}