import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/format.dart';
import '../../core/voice_match.dart';
import '../../data/extra_missions.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../widgets/step_kiosk.dart';

part 'cinema_widgets.dart';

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

  /// 좌석 배치: A~F 여섯 줄, 한 줄에 여덟 자리(가운데에 통로).
  static const _rows = ['A', 'B', 'C', 'D', 'E', 'F'];
  static const _perRow = 8;

  final CinemaBooking _b = CinemaBooking();
  final _day = DateTime.now();
  List<Movie>? _movies;
  List<String> _times = builtinShowTimes;
  bool _paying = false;
  int _paymentAttempt = 0;
  String? _ticketNumber;
  MissionGrade? _grade;

  String get _date =>
      '${_day.month}월 ${_day.day}일 (${'월화수목금토일'[_day.weekday - 1]})';
  String get _hall => '${_movies!.indexOf(_b.movie!) + 1}관';

  @override
  void goTo(int next) {
    _paymentAttempt++;
    _paying = false;
    super.goTo(next);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var (movies, times) = await (widget.repository ?? MissionRepository())
        .fetchMovies();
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
    if (_b.movie != m) {
      _b
        ..movie = m
        ..time = null
        ..seats.clear();
    }
    goTo(1);
  }

  void _pickTime(String t) {
    say('${showTimeText(t)} 상영을 선택했어요.');
    if (_b.time != t) {
      _b
        ..time = t
        ..seats.clear();
    }
    goTo(2);
  }

  /// 이미 팔린 자리. 영화와 시각에 따라 달라지되 같은 상영이면 늘 같다(연습용).
  bool _sold(String seat, {String? time}) {
    final key = '${_b.movie!.title}${time ?? _b.time}$seat';
    return key.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0xFFFF) % 5 == 0;
  }

  List<String> get _allSeats => [
    for (final r in _rows)
      for (var n = 1; n <= _perRow; n++) '$r$n',
  ];

  void _toggleSeat(String seat) {
    // 고른 자리를 풀거나, 다 고른 뒤 다른 자리로 바꾸면 실수로 센다.
    if (_b.seats.contains(seat) || _b.seats.length >= _b.people) {
      countMistake('좌석');
    }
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
    final free = <String>[];
    // 같은 줄, 통로 한쪽에서 이어진 자리를 우선한다.
    for (final row in _rows.reversed) {
      var adjacent = <String>[];
      for (var n = 1; n <= _perRow; n++) {
        if (n == _perRow ~/ 2 + 1) adjacent = [];
        final seat = '$row$n';
        if (_sold(seat)) {
          adjacent = [];
          continue;
        }
        free.add(seat);
        adjacent.add(seat);
        if (adjacent.length == _b.people) {
          _selectSeats(adjacent);
          return;
        }
      }
    }
    _selectSeats(free.take(_b.people));
  }

  void _selectSeats(Iterable<String> seats) {
    // 이미 고른 자리를 말로 다른 자리로 바꾸면 실수로 센다.
    final next = seats.toList();
    if (_b.seats.isNotEmpty &&
        (_b.seats.length != next.length || !_b.seats.every(next.contains))) {
      countMistake('좌석');
    }
    setState(() {
      _b.seats
        ..clear()
        ..addAll(next);
    });
    say('${_b.seats.join(', ')} 자리를 골랐어요.');
  }

  Future<void> _pay() async {
    if (_paying) return;
    final attempt = ++_paymentAttempt;
    say('카드 결제를 선택했어요. 카드를 꽂아 주세요.');
    setState(() => _paying = true);
    final mission = currentMission.value;
    final grade = mission == null
        ? null
        : gradeCinemaMission(mission, _b, missionElapsedSec);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted || attempt != _paymentAttempt) return;
    setState(() {
      _grade = grade;
      _ticketNumber =
          'KS-${DateTime.now().microsecondsSinceEpoch.toRadixString(36).toUpperCase()}';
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
          if ([a, t, s].any((n) => n != null && n > 8)) {
            say('요금 종류마다 최대 여덟 명까지 선택할 수 있어요.');
            return true;
          }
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
      icon: Icons.local_movies_outlined,
      color: _wine,
      labels: _labels,
      guide: guide,
      body: body,
      bottom: bottom,
      onVoice: _onVoice,
    );
  }

  (String, Widget, Widget?) _stepView() => switch (step) {
    0 => ('보실 영화의 포스터를 눌러 주세요.', _movieBody(), null),
    1 => ('원하는 상영 시각을 골라 주세요.', _timeBody(), null),
    2 => (
      '요금별로 관람 인원을 골라 주세요.',
      _peopleBody(),
      ElevatedButton(
        onPressed: _b.people == 0 ? null : () => goTo(3),
        child: Text(
          _b.people == 0 ? '사람 수를 골라 주세요' : '${_b.peopleText} · 자리 고르기',
          textAlign: TextAlign.center,
        ),
      ),
    ),
    3 => (
      '앉을 자리를 ${_b.people}개 눌러 주세요.',
      _seatBody(),
      ElevatedButton(
        onPressed: _b.seats.length == _b.people ? () => goTo(4) : null,
        child: Text(
          _b.seats.length == _b.people
              ? '${_b.seats.length}석 · 결제하기'
              : '자리를 ${_b.people - _b.seats.length}개 더 골라 주세요',
          textAlign: TextAlign.center,
        ),
      ),
    ),
    _ => (
      _paying ? '카드 승인 중이에요.' : '예매 내역을 확인하고 카드를 꽂아 주세요.',
      _payBody(),
      null,
    ),
  };

  Widget _movieBody() {
    final movies = _movies;
    if (movies == null) return const Center(child: CircularProgressIndicator());
    return _CinemaPage(
      dark: true,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/cinema/auditorium.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, .4),
                  excludeFromSemantics: true,
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xff231519),
                        Colors.black.withValues(alpha: .08),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _date,
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const _CinemaHeading('오늘 상영작', dark: true),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _CinemaGrid(
          minWidth: 110,
          maxColumns: 5,
          children: [
            for (final movie in movies)
              _MovieTile(movie: movie, onTap: () => _pickMovie(movie)),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          movies.any((m) => m.fromPublicData)
              ? '상영작 출처 · 영화진흥위원회 일별 박스오피스'
              : '연습용 상영작',
          style: const TextStyle(color: _dim, fontSize: 15),
        ),
      ],
    );
  }

  Widget _screening() => _ScreeningHeader(
    movie: _b.movie!,
    detail: [_date, ?_b.time, _hall, '2D'].join(' · '),
  );

  Widget _timeBody() => _CinemaPage(
    children: [
      _ScreeningHeader(movie: _b.movie!, detail: '$_date · $_hall · 2D'),
      const SizedBox(height: 20),
      const _CinemaHeading('상영시간표'),
      const SizedBox(height: 12),
      _CinemaGrid(
        minWidth: 128,
        maxColumns: 4,
        children: [
          for (final t in _times)
            _ShowtimeTile(
              time: t,
              freeSeats: _allSeats
                  .where((seat) => !_sold(seat, time: t))
                  .length,
              onTap: () => _pickTime(t),
            ),
        ],
      ),
    ],
  );

  Widget _peopleBody() {
    void change(void Function() update) => setState(() {
      update();
      _b.seats.clear();
    });
    return _CinemaPage(
      width: 640,
      children: [
        _screening(),
        const SizedBox(height: 20),
        const _CinemaHeading('관람 인원'),
        const SizedBox(height: 12),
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
          '총 ${_b.people}명 · ${won(_b.totalPrice)}',
          textAlign: TextAlign.right,
          style: const TextStyle(
            color: _wine,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          '경로 요금은 입장할 때 신분증을 확인할 수 있어요.',
          style: TextStyle(fontSize: 16, color: Color(0xff635b59)),
        ),
      ],
    );
  }

  Widget _seatBody() => _CinemaPage(
    dark: true,
    width: 580,
    children: [
      _CinemaHeading('$_hall 좌석 선택', dark: true),
      const SizedBox(height: 4),
      Text(
        '${_b.movie!.title} · ${_b.time} · ${_b.people}명',
        style: const TextStyle(color: _dim, fontSize: 17),
      ),
      const SizedBox(height: 16),
      const _AuditoriumScreen(),
      const SizedBox(height: 14),
      for (final row in _rows)
        Row(
          children: [
            SizedBox(
              width: 20,
              child: Text(
                row,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _dim,
                ),
              ),
            ),
            for (var n = 1; n <= _perRow; n++) ...[
              if (n == _perRow ~/ 2 + 1) const SizedBox(width: 12),
              Expanded(
                child: _SeatButton(
                  name: '$row$n',
                  number: n,
                  sold: _sold('$row$n'),
                  selected: _b.seats.contains('$row$n'),
                  onTap: () => _toggleSeat('$row$n'),
                ),
              ),
            ],
          ],
        ),
      const SizedBox(height: 12),
      const Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 4,
        children: [
          _SeatKey(_SeatButton.available, '선택 가능'),
          _SeatKey(_gold, '선택한 좌석'),
          _SeatKey(_SeatButton.occupied, '판매 완료', sold: true),
        ],
      ),
      const SizedBox(height: 18),
      Text(
        '선택 좌석  ${_b.seats.length} / ${_b.people}',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 19,
        ),
      ),
      if (_b.seats.isNotEmpty)
        Text(
          _b.seats.join('  ·  '),
          style: const TextStyle(color: _gold, fontSize: 17),
        ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: Colors.white,
          side: const BorderSide(color: _dim),
        ),
        onPressed: _autoSeats,
        icon: const Icon(Icons.event_seat_outlined),
        label: const Text('알아서 골라 주기'),
      ),
    ],
  );

  Widget _payBody() => _CinemaPage(
    width: 560,
    children: [
      _TicketSummary(booking: _b, date: _date, hall: _hall),
      const SizedBox(height: 16),
      Material(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          enabled: !_paying,
          child: InkWell(
            onTap: _paying ? null : _pay,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  if (_paying)
                    const SizedBox.square(
                      dimension: 40,
                      child: CircularProgressIndicator(color: _gold),
                    )
                  else
                    const Icon(Icons.credit_card, size: 44, color: _gold),
                  const SizedBox(height: 6),
                  Text(
                    _paying ? '카드 승인 중' : '카드 결제',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _paying ? '잠시만 기다려 주세요.' : '이곳을 누르면 카드 삽입을 연습해요.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: _dim),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: 126,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: _gold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );

  (String, Widget, Widget?) _doneStep() => (
    '입장권이 나왔어요. $_hall에서 관람해 주세요.',
    _CinemaPage(
      width: 560,
      children: [
        MissionOutcome(
          grade: _grade,
          answer: _b.answer,
          okText: '미션대로 예매했어요.',
          failText: '미션과 다르게 예매했어요.',
        ),
        _TicketSummary(
          booking: _b,
          date: _date,
          hall: _hall,
          ticketNumber: _ticketNumber,
        ),
      ],
    ),
    ElevatedButton(onPressed: leave, child: const Text('확인')),
  );
}
