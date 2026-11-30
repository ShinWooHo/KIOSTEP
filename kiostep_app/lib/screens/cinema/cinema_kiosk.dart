import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/voice_match.dart';
import '../../data/extra_missions.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../widgets/step_kiosk.dart';

/// 영화관 무인 발권기 연습.
///
/// 상영작은 영화진흥위원회(KOBIS) 일별 박스오피스 공공데이터를 서버가 받아 준 것이다.
/// 다른 업종과 다른 점은 요금 종류(일반·청소년·경로 우대)를 사람마다 나눠 고르는 것과,
/// 좌석 배치도에서 사람 수만큼 자리를 직접 골라야 하는 것이다.
class CinemaKiosk extends StatefulWidget {
  const CinemaKiosk({super.key, this.repository});

  /// 테스트에서 가짜 서버를 넣을 때 쓴다.
  final MissionRepository? repository;

  @override
  State<CinemaKiosk> createState() => _CinemaKioskState();
}

class _CinemaKioskState extends State<CinemaKiosk> with StepKiosk {
  static const _labels = ['영화', '시간', '인원', '좌석', '결제'];
  static const _color = Color(0xFF3B1E6E);

  /// 좌석 배치: A~F 여섯 줄, 한 줄에 여덟 자리(가운데에 통로).
  static const _rows = ['A', 'B', 'C', 'D', 'E', 'F'];
  static const _perRow = 8;

  final CinemaBooking _b = CinemaBooking();
  List<Movie>? _movies;
  List<String> _times = builtinShowTimes;
  bool _paying = false;
  MissionGrade? _grade;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var (movies, times) =
        await (widget.repository ?? MissionRepository()).fetchMovies();
    // 미션의 영화나 상영 시각이 오늘 목록에 없으면(앱에 넣어 둔 미션을 할 때) 더해 준다.
    final goal = currentMission.value?.cinemaGoal;
    if (goal != null) {
      if (!movies.any((m) => m.title == goal.movie)) {
        movies = [...movies, Movie(movies.length + 1, goal.movie)];
      }
      if (!times.contains(goal.time)) times = [...times, goal.time]..sort();
    }
    if (!mounted) return;
    setState(() {
      _movies = movies;
      _times = times;
    });
  }

  void _pickMovie(Movie m) {
    say('${m.title}를 선택했어요.');
    _b.movie = m;
    goTo(1);
  }

  void _pickTime(String t) {
    say('${showTimeText(t)} 상영을 선택했어요.');
    _b
      ..time = t
      ..seats.clear();
    goTo(2);
  }

  /// 이미 팔린 자리. 영화와 시각에 따라 달라지되 같은 상영이면 늘 같다(연습용).
  bool _sold(String seat) {
    final key = '${_b.movie?.title}${_b.time}$seat';
    return key.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0xFFFF) % 5 == 0;
  }

  List<String> get _allSeats => [
    for (final r in _rows)
      for (var n = 1; n <= _perRow; n++) '$r$n',
  ];

  void _toggleSeat(String seat) {
    setState(() {
      if (_b.seats.contains(seat)) {
        _b.seats.remove(seat);
      } else if (_b.seats.length < _b.people) {
        _b.seats.add(seat);
      } else {
        // 사람 수만큼만 고를 수 있다. 가장 먼저 고른 자리를 풀고 새 자리를 고른다.
        _b.seats
          ..removeAt(0)
          ..add(seat);
      }
    });
    say('$seat 자리. ${_b.seats.length}개 골랐어요.');
  }

  /// 뒤쪽 줄부터 비어 있는 자리를 사람 수만큼 나란히 고른다(말로 "알아서 골라 줘").
  void _autoSeats() {
    final free = [
      for (final s in _allSeats.reversed)
        if (!_sold(s)) s,
    ];
    setState(() {
      _b.seats
        ..clear()
        ..addAll(free.take(_b.people));
    });
    say('${_b.seats.join(', ')} 자리를 골랐어요.');
  }

  Future<void> _pay() async {
    if (_paying) return;
    say('카드 결제를 선택했어요. 카드를 꽂아 주세요.');
    setState(() => _paying = true);
    final mission = currentMission.value;
    final grade = mission == null
        ? null
        : gradeCinemaMission(mission, _b, missionElapsedSec);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    setState(() {
      _grade = grade;
      _paying = false;
      finished = true;
    });
    say('결제가 끝났어요. 입장권을 받아 주세요.');
  }

  // ───────────── 말로 하기 ─────────────

  /// "세 시 이십 분", "15시 20분", "3시 20분" → 상영 시각. 없으면 null.
  String? _timeFromVoice(String heard) {
    final text = heard.replaceAll(RegExp(r'\s+'), '');
    final m = RegExp(r'(\d{1,2})시(\d{1,2})?').firstMatch(text);
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final min = int.tryParse(m.group(2) ?? '');
    for (final t in _times) {
      final th = int.parse(t.substring(0, 2));
      final tm = int.parse(t.substring(3));
      final sameHour = th == h || (th > 12 && th - 12 == h);
      if (sameHour && (min == null || min == tm)) return t;
    }
    return null;
  }

  /// "경로 두 명", "일반 1명 청소년 1명" → 말한 요금 종류의 사람 수.
  int? _countOf(String heard, List<String> words) {
    const num = r'(\d+|한|두|세|네|다섯|여섯)';
    const values = {'한': 1, '두': 2, '세': 3, '네': 4, '다섯': 5, '여섯': 6};
    final text = heard.replaceAll(RegExp(r'\s+'), '');
    for (final w in words) {
      final m = RegExp('$w$num(명|사람|장)?').firstMatch(text);
      if (m != null) return int.tryParse(m.group(1)!) ?? values[m.group(1)!];
    }
    return null;
  }

  Future<bool> _onVoice(String heard) async {
    if (finished) {
      if (VoiceMatch.hasAny(heard, ['확인', '끝', '받았'])) {
        leave();
        return true;
      }
      return false;
    }
    switch (step) {
      case 0:
        final movies = _movies ?? const <Movie>[];
        final i = VoiceMatch.bestName(heard, [for (final m in movies) m.title]);
        if (i < 0) return false;
        _pickMovie(movies[i]);
        return true;
      case 1:
        final t = _timeFromVoice(heard);
        if (t == null) return false;
        _pickTime(t);
        return true;
      case 2:
        final a = _countOf(heard, ['일반', '어른', '성인']);
        final t = _countOf(heard, ['청소년', '학생']);
        final s = _countOf(heard, ['경로', '어르신', '우대']);
        if (a != null || t != null || s != null) {
          setState(() {
            // 말한 종류만 그 수로 바꾸고, 말하지 않은 종류는 0명으로 둔다.
            _b
              ..adults = a ?? 0
              ..teens = t ?? 0
              ..seniors = s ?? 0
              ..seats.clear();
          });
          say('${_b.peopleText}으로 바꿨어요.');
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['확인', '다음'])) {
          if (_b.people == 0) {
            say('먼저 사람 수를 골라 주세요.');
          } else {
            goTo(3);
          }
          return true;
        }
        return false;
      case 3:
        if (VoiceMatch.hasAny(heard, ['알아서', '자동', '아무', '추천', '뒤쪽'])) {
          _autoSeats();
          return true;
        }
        final seat = RegExp(r'([A-Fa-f])\s*(\d)').firstMatch(heard);
        if (seat != null) {
          final name = '${seat.group(1)!.toUpperCase()}${seat.group(2)}';
          if (_allSeats.contains(name) && !_sold(name)) {
            _toggleSeat(name);
            return true;
          }
          say('$name 자리는 고를 수 없어요.');
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['확인', '다음', '결제'])) {
          if (_b.seats.length != _b.people) {
            say('자리를 ${_b.people}개 골라 주세요.');
          } else {
            goTo(4);
          }
          return true;
        }
        return false;
      default:
        if (VoiceMatch.hasAny(heard, ['카드', '결제', '꽂'])) {
          await _pay();
          return true;
        }
        return false;
    }
  }

  // ───────────── 화면 ─────────────

  @override
  Widget build(BuildContext context) {
    final (guide, body, bottom) = finished ? _doneStep() : _stepView();
    return frame(
      brand: '키오스텝 시네마',
      icon: Icons.movie,
      color: _color,
      labels: _labels,
      guide: guide,
      body: body,
      bottom: bottom,
      onVoice: _onVoice,
    );
  }

  (String, Widget, Widget?) _stepView() => switch (step) {
    0 => ('보실 영화를 눌러 주세요.', _movieBody(), null),
    1 => ('몇 시 영화를 보실 건가요?', _timeBody(), null),
    2 => (
      '몇 명이 보시나요? 만 65세 이상은 경로를 올려 주세요.',
      _peopleBody(),
      ElevatedButton(
        onPressed: _b.people == 0 ? null : () => goTo(3),
        child: Text(
          _b.people == 0 ? '사람 수를 골라 주세요' : '${_b.peopleText} · 자리 고르기',
        ),
      ),
    ),
    3 => (
      '앉을 자리를 ${_b.people}개 눌러 주세요. 회색은 이미 팔린 자리예요.',
      _seatBody(),
      ElevatedButton(
        onPressed: _b.seats.length == _b.people ? () => goTo(4) : null,
        child: Text(
          _b.seats.length == _b.people
              ? '${_b.seats.join(', ')} · 결제하기'
              : '자리를 ${_b.people - _b.seats.length}개 더 골라 주세요',
        ),
      ),
    ),
    _ => (
      _paying ? '결제 중이에요. 잠시만 기다려 주세요.' : '${won(_b.totalPrice)}을 카드로 결제해 주세요.',
      _payBody(),
      null,
    ),
  };

  Widget _movieBody() {
    final movies = _movies;
    if (movies == null) return const Center(child: CircularProgressIndicator());
    final public = movies.any((m) => m.fromPublicData);
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          public
              ? '어제 관객이 많았던 영화 순서예요 (영화진흥위원회 박스오피스)'
              : '상영 중인 영화예요 (연습용 목록)',
          style: const TextStyle(fontSize: 17, color: Colors.black54),
        ),
        const SizedBox(height: 10),
        for (final m in movies) ...[
          KioskCard(
            onTap: () => _pickMovie(m),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: _color,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${m.rank}',
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (m.audience > 0)
                        Text(
                          '누적 관객 ${(m.audience / 10000).toStringAsFixed(0)}만 명',
                          style: const TextStyle(fontSize: 17, color: Colors.black54),
                        ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 32, color: _color),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _timeBody() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          _b.movie?.title ?? '',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text('오늘 · 3관', style: TextStyle(fontSize: 18, color: Colors.black54)),
        const SizedBox(height: 14),
        for (final t in _times) ...[
          KioskCard(
            onTap: () => _pickTime(t),
            child: Row(
              children: [
                const Icon(Icons.schedule, size: 34, color: _color),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        showTimeText(t),
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$t 시작',
                        style: const TextStyle(fontSize: 17, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 32, color: _color),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _peopleBody() {
    void change(void Function() f) => setState(() {
      f();
      _b.seats.clear();
    });
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KioskCard(
          child: Column(
            children: [
              CountRow(
                label: '일반',
                note: won(cinemaAdultPrice),
                value: _b.adults,
                onChanged: (v) => change(() => _b.adults = v),
              ),
              const Divider(height: 26),
              CountRow(
                label: '청소년',
                note: '만 18세 이하 · ${won(cinemaTeenPrice)}',
                value: _b.teens,
                onChanged: (v) => change(() => _b.teens = v),
              ),
              const Divider(height: 26),
              CountRow(
                label: '경로',
                note: '만 65세 이상 · ${won(cinemaSeniorPrice)}',
                value: _b.seniors,
                onChanged: (v) => change(() => _b.seniors = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '모두 ${_b.people}명 · ${won(_b.totalPrice)}',
          textAlign: TextAlign.right,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          '경로 요금은 입장할 때 신분증을 보여 달라고 할 수 있어요.',
          style: TextStyle(fontSize: 17, color: Colors.black54),
        ),
      ],
    );
  }

  /// 좌석 배치도. 맨 위가 화면(스크린)이고, 줄마다 가운데에 통로가 있다.
  Widget _seatBody() {
    Widget seat(String name) {
      final sold = _sold(name);
      final picked = _b.seats.contains(name);
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: AspectRatio(
            aspectRatio: 1,
            child: Semantics(
              label: '$name 자리${sold ? ', 팔린 자리' : ''}',
              selected: picked,
              child: Material(
                color: sold
                    ? const Color(0xFFD5DAE1)
                    : (picked ? _color : Colors.white),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(7),
                  side: BorderSide(
                    color: sold ? const Color(0xFFD5DAE1) : _color,
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: sold ? null : () => _toggleSeat(name),
                  child: Center(
                    child: Text(
                      name.substring(1),
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: sold
                            ? const Color(0xFF8A93A0)
                            : (picked ? Colors.white : _color),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      children: [
        Container(
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF2E3440),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            '화면 (스크린)',
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: 15, color: Colors.white),
          ),
        ),
        const SizedBox(height: 14),
        for (final r in _rows)
          Row(
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  r,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              for (var n = 1; n <= _perRow; n++) ...[
                if (n == _perRow ~/ 2 + 1) const SizedBox(width: 14), // 가운데 통로
                seat('$r$n'),
              ],
            ],
          ),
        const SizedBox(height: 12),
        // 글씨를 키우면 한 줄에 다 들어가지 않으므로 넘치면 다음 줄로 내린다.
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 6,
          children: [
            _legend(Colors.white, '고를 수 있음'),
            _legend(_color, '고른 자리'),
            _legend(const Color(0xFFD5DAE1), '팔린 자리'),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: _autoSeats,
          child: const Text('알아서 골라 주기'),
        ),
      ],
    );
  }

  Widget _legend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: _color, width: 1.5),
        ),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(fontSize: 15)),
    ],
  );

  Widget _payBody() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KioskCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _b.movie?.title ?? '',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                '오늘 ${showTimeText(_b.time ?? '00:00')} · 3관',
                style: const TextStyle(fontSize: 19),
              ),
              Text('${_b.peopleText} · 자리 ${_b.seats.join(', ')}',
                  style: const TextStyle(fontSize: 19)),
              const Divider(height: 22),
              Text(
                '낼 돈 ${won(_b.totalPrice)}',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: _color,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_paying)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          KioskCard(
            onTap: _pay,
            child: const Row(
              children: [
                Icon(Icons.credit_card, size: 44, color: _color),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '카드 결제',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '누르면 카드를 꽂은 것으로 해요 (연습)',
                        style: TextStyle(fontSize: 18, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  (String, Widget, Widget?) _doneStep() {
    return (
      '입장권이 나왔어요. 상영 10분 전까지 3관으로 가세요.',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MissionOutcome(
            grade: _grade,
            answer: _b.answer,
            okText: '미션대로 예매했어요.',
            failText: '미션과 다르게 예매했어요.',
          ),
          KioskCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '입장권 (연습)',
                  style: TextStyle(fontSize: 17, color: Colors.black54),
                ),
                const SizedBox(height: 6),
                Text(
                  _b.movie?.title ?? '',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const Divider(height: 22),
                _row('상영', '오늘 ${showTimeText(_b.time ?? '00:00')}'),
                _row('상영관', '3관'),
                _row('자리', _b.seats.join(', ')),
                _row('인원', _b.peopleText),
                _row('결제', '카드 ${won(_b.totalPrice)}'),
              ],
            ),
          ),
        ],
      ),
      ElevatedButton(onPressed: leave, child: const Text('확인')),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: const TextStyle(fontSize: 19, color: Colors.black54),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}
