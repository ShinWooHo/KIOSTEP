import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/cinema_seat_voice.dart';
import '../../core/format.dart';
import '../../core/kiosk_layout_picker.dart';
import '../../core/voice_match.dart';
import '../../data/cinema_seat_inventory.dart';
import '../../data/extra_missions.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../data/models.dart';
import '../../widgets/kiosk_card_grid.dart';
import '../../widgets/notebook_theme.dart';
import '../../widgets/number_pad.dart';
import '../../widgets/practice_payment_device.dart';
import '../../widgets/practice_tone.dart';
import '../../widgets/step_kiosk.dart';
import 'cinema_voice_title.dart';

part 'cinema_checkout.dart';
part 'cinema_widgets.dart';

enum CinemaLayout {
  posterWall('영화 포스터를 골라 주세요.'),
  filmList('목록에서 영화를 골라 주세요.'),
  hallBoard('상영관별로 영화를 골라 주세요.');

  const CinemaLayout(this.movieGuide);
  final String movieGuide;
}

/// 영화관 무인 발권기 연습.
///
/// 상영작은 영화진흥위원회(KOBIS) 일별 박스오피스 공공데이터를 서버가 받아 준 것이다.
/// 다른 업종과 다른 점은 요금 종류(일반·청소년·경로 우대)를 사람마다 나눠 고르는 것과,
/// 좌석 배치도에서 사람 수만큼 자리를 직접 골라야 하는 것이다.
class CinemaKiosk extends StatefulWidget {
  const CinemaKiosk({super.key, this.repository, this.now, this.layout});

  /// 테스트에서 가짜 서버를 넣을 때 쓴다.
  final MissionRepository? repository;
  final DateTime Function()? now;
  final CinemaLayout? layout;

  @override
  State<CinemaKiosk> createState() => _CinemaKioskState();
}

class _CinemaKioskState extends State<CinemaKiosk> with StepKiosk {
  static final _layouts = KioskLayoutPicker(CinemaLayout.values);
  late final CinemaLayout _layout;
  static const _labels = ['영화', '시간', '인원', '좌석', '확인', '방법', '결제'];

  /// 좌석 배치: A~F 여섯 줄, 한 줄에 여덟 자리(가운데에 통로).
  static const _rows = CinemaSeatInventory.rows;
  static const _perRow = CinemaSeatInventory.seatsPerRow;

  final _inventory = CinemaSeatInventory();
  final CinemaBooking _b = CinemaBooking();
  List<Movie>? _movies;
  Timer? _nextStart;
  String? _timeNotice;
  String _missionNotice = '이 미션의 영화나 회차는 현재 선택할 수 없어요.';
  _CinemaTender? _tender;
  _TerminalPhase _phase = _TerminalPhase.ready;
  String _voucherDigits = '';
  bool _voucherError = false;
  int _paymentAttempt = 0;
  String? _ticketNumber;
  MissionGrade? _grade;

  DateTime get _now => (widget.now?.call() ?? DateTime.now()).toUtc();
  String get _date {
    final date = _b.movie?.showDate ?? _movies!.first.showDate!;
    final day = DateTime.parse('${date}T00:00:00Z');
    return '${day.month}월 ${day.day}일 (${'월화수목금토일'[day.weekday - 1]})';
  }

  String get _hall => '${_b.movie!.hall ?? _b.movie!.rank}관';
  String get _runtime =>
      '${_b.movie!.runtimeEstimated ? '약 ' : ''}${_b.movie!.runtimeMinutes}분';

  @override
  void goTo(int next) {
    _paymentAttempt++;
    _phase = _TerminalPhase.ready;
    _voucherDigits = '';
    _voucherError = false;
    if (next != 6) _tender = null;
    _grade = null;
    super.goTo(next);
  }

  @override
  void initState() {
    super.initState();
    _layout = widget.layout ?? _layouts.next();
    _load();
  }

  @override
  void dispose() {
    _nextStart?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    var (movies, times) = await (widget.repository ?? MissionRepository())
        .fetchMovies();
    if (!mounted) return;
    // 이전 버전 서버가 보내는 포스터 미확인 작품도 목록에서 제외한다.
    movies = movies
        .where((m) => (!m.fromPublicData || m.posterUrl != null) &&
            (m.showDate == null || m.screenings.isNotEmpty))
        .toList();
    if (movies.isEmpty) {
      movies = builtinMovies;
      times = builtinShowTimes;
    }
    final mission = currentMission.value;
    final goal = mission?.cinemaGoal;
    // 내장 미션은 정해진 시각이 있는 별도 연습 시간표를 쓴다.
    final localMission = goal != null &&
        goal.showDate == null && !mission!.id.startsWith('ai-') &&
        builtinMovies.any((m) => m.title == goal.movie);
    if (localMission) {
      movies = builtinMovies;
      times = builtinShowTimes;
    }
    final korea = _now.add(const Duration(hours: 9));
    final current = korea.toIso8601String().substring(11, 16);
    final useTomorrow = localMission
        ? goal.time.compareTo(current) <= 0
        : !times.any((t) => t.compareTo(current) > 0);
    final day = useTomorrow ? korea.add(const Duration(days: 1)) : korea;
    _movies = [
      for (final movie in movies)
        if (movie.showDate != null) movie
        else if (goal?.showDate == null) movie.withPracticeTimes(day, times),
    ];
    _refreshAvailability();
  }

  void _reload() {
    _nextStart?.cancel();
    _b
      ..movie = null
      ..time = null
      ..seats.clear();
    _movies = null;
    goTo(0);
    _load();
  }

  /// 상영 시작 시각마다 한 번만 목록을 갱신한다. 음성 선택과 결제 시에도 다시 확인한다.
  void _refreshAvailability() {
    if (!mounted || finished) return;
    final now = _now;
    final goal = currentMission.value?.cinemaGoal;
    if (goal != null) {
      final target = _movies!.where((movie) =>
          movie.title == goal.movie &&
          (goal.showDate == null || movie.showDate == goal.showDate) &&
          (goal.hall == null || movie.hall == goal.hall)).firstOrNull;
      final show = target?.screenings.where((s) =>
          s.time == goal.time && target.canBook(s, now)).firstOrNull;
      if (show == null || (goal.totalPrice != null &&
          show.total(goal.adults, goal.teens, goal.seniors) != goal.totalPrice)) {
        if (show != null) _missionNotice = '요금이 바뀌어 새 미션이 필요해요.';
        _movies = [];
        goTo(0);
        return;
      }
    }
    if (step >= 2 && !_b.movie!.canBook(_b.screening!, now)) {
      _b.seats.clear();
      _timeNotice = '선택하신 상영이 시작됐어요. 다른 시각을 골라 주세요.';
      goTo(1);
    } else {
      setState(() {});
    }
    final starts = [
      for (final m in _movies!)
        for (final show in m.screenings)
          if (m.canBook(show, now)) m.startsAt(show),
    ]..sort();
    if (starts.isNotEmpty) {
      _nextStart = Timer(starts.first.difference(now), _refreshAvailability);
    }
  }

  void _pickMovie(Movie m) {
    _timeNotice = null;
    say('${m.title}를 선택했어요.');
    if (_b.movie != m) {
      _b
        ..movie = m
        ..time = null
        ..seats.clear();
    }
    goTo(1);
  }

  void _pickTime(CinemaScreening show) {
    if (!_b.movie!.canBook(show, _now)) {
      setState(() => _timeNotice = '예매가 마감된 회차예요. 다른 시각을 골라 주세요.');
      say(_timeNotice!);
      return;
    }
    _timeNotice = null;
    final t = show.time;
    say('${showTimeText(t)} 상영을 선택했어요.');
    if (_b.time != t) {
      _b
        ..time = t
        ..seats.clear();
    }
    goTo(2);
  }

  List<String> _missionSeats(String time) {
    final goal = currentMission.value?.cinemaGoal;
    final movie = _b.movie!;
    if (goal == null || goal.movie != movie.title || goal.time != time ||
        (goal.showDate != null && goal.showDate != movie.showDate) ||
        (goal.hall != null && goal.hall != (movie.hall ?? movie.rank))) {
      return const [];
    }
    return goal.seats;
  }

  Set<String> _soldSeats(String time) {
    final movie = _b.movie!;
    return _inventory.soldFor(
      (movie: movie.title, date: movie.showDate, hall: movie.hall ?? movie.rank, time: time),
      missionSeats: _missionSeats(time),
    );
  }

  bool _sold(String seat) => _soldSeats(_b.time!).contains(seat);

  Future<void> _showSoldSeats(List<String> seats) {
    final labels = seats.join(', ');
    const title = '판매된 좌석입니다';
    const guidance = '다른 좌석을 선택해 주세요.';
    say('$labels. $title. $guidance');
    return showNotebookDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text(title),
        content: Text('$labels\n$guidance', style: const TextStyle(fontSize: 20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  List<String> get _allSeats => CinemaSeatInventory.allSeats;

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
    final targets = _missionSeats(_b.time!);
    if (targets.isNotEmpty && targets.length == _b.people) {
      _selectSeats(targets);
      return;
    }
    final free = <String>[];
    // 같은 줄, 통로 한쪽에서 이어진 자리를 우선한다.
    for (final row in _rows.reversed) {
      var adjacent = <String>[];
      for (var n = 1; n <= _perRow; n++) {
        if (n == CinemaSeatInventory.aisleAfter + 1) adjacent = [];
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
    if (!_b.seats.every(next.contains)) {
      countMistake('좌석');
    }
    setState(() {
      _b.seats
        ..clear()
        ..addAll(next);
    });
    say('${_b.seats.join(', ')} 자리를 골랐어요.');
  }

  bool _canStillPay() {
    if (!_b.movie!.canBook(_b.screening!, _now)) {
      _nextStart?.cancel();
      _refreshAvailability();
      say('선택하신 상영이 시작됐어요.');
      return false;
    }
    return true;
  }

  void _chooseTender(_CinemaTender tender) {
    if (step != 5 || _tender != null) return;
    setState(() => _tender = tender);
    if (MediaQuery.disableAnimationsOf(context)) goTo(6);
  }

  void _setVoucher(String digits) {
    if (_phase != _TerminalPhase.ready ||
        digits.length > _trainingVoucher.length) {
      return;
    }
    setState(() {
      _voucherDigits = digits;
      _voucherError = false;
    });
  }

  Future<void> _useTerminal() async {
    final tender = _tender;
    if (finished ||
        step != 6 ||
        tender == null ||
        (_phase != _TerminalPhase.ready && _phase != _TerminalPhase.takeCard)) {
      return;
    }
    if (!_canStillPay()) return;
    if (tender == _CinemaTender.voucher && _voucherDigits != _trainingVoucher) {
      setState(() {
        _voucherDigits = '';
        _voucherError = true;
      });
      say('연습용 번호 $_trainingVoucher을 다시 입력해 주세요.');
      return;
    }

    final takingCard = _phase == _TerminalPhase.takeCard;
    final attempt = ++_paymentAttempt;
    if (!takingCard) {
      // 미션 채점과 서버 확인에 쓸 결제 방법. 미션은 카드 결제나 휴대폰 결제 중 하나를 정한다.
      _b.pay = switch (tender) {
        _CinemaTender.card => PayMethod.card,
        _CinemaTender.mobile => PayMethod.phone,
        _ => null,
      };
      _b.payLabel = tender.label;
      final mission = currentMission.value;
      _grade = mission == null
          ? null
          : gradeCinemaMission(mission, _b, missionElapsedSec);
    }
    setState(
      () => _phase = takingCard
          ? _TerminalPhase.ejecting
          : _TerminalPhase.processing,
    );
    say(takingCard ? '카드를 꺼내고 있어요.' : tender.processing);
    await Future<void>.delayed(takingCard ? _ejectDuration : _approvalDuration);
    if (!mounted || attempt != _paymentAttempt || !_canStillPay()) return;
    if (!takingCard && tender == _CinemaTender.card) {
      setState(() => _phase = _TerminalPhase.takeCard);
      say('승인이 끝났어요. 카드를 뽑아 주세요.');
      return;
    }
    setState(() {
      _ticketNumber =
          'KS-${DateTime.now().microsecondsSinceEpoch.toRadixString(36).toUpperCase()}';
      finished = true;
    });
    say('결제가 끝났어요. 입장권을 받아 주세요.');
  }

  // ───────────── 말로 하기 ─────────────

  /// "세 시 이십 분", "15시 20분", "3시 20분" → 상영 시각. 없으면 null.
  CinemaScreening? _timeFromVoice(String heard) {
    final text = heard.replaceAll(RegExp(r'\s+'), '');
    final m = RegExp(r'(\d{1,2})시(\d{1,2})?').firstMatch(text);
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final min = int.tryParse(m.group(2) ?? '');
    for (final show in _b.movie!.screenings) {
      final t = show.time;
      final th = int.parse(t.substring(0, 2));
      final tm = int.parse(t.substring(3));
      final sameHour = th == h || (th > 12 && th - 12 == h);
      if (sameHour && (min == null || min == tm)) return show;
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
        final i = matchCinemaMovieTitle(heard, [for (final m in movies) m.title]);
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
        final requested = cinemaSeatsFromSpeech(heard);
        if (requested.isNotEmpty) {
          final soldSeats = _soldSeats(_b.time!);
          final sold = requested.where(soldSeats.contains).toList();
          if (sold.isNotEmpty) {
            await _showSoldSeats(sold);
            return true;
          }
          for (final seat in requested) {
            if (!_allSeats.contains(seat)) {
              say('$seat 자리는 고를 수 없어요.');
              return true;
            }
          }
          if (requested.length > _b.people) {
            say('인원에 맞게 자리를 ${_b.people}개까지 골라 주세요.');
          } else if (requested.length == 1) {
            _toggleSeat(requested.single);
          } else {
            // 말한 좌석을 우선하고, 인원이 넘치면 터치와 같이 이전 선택부터 푼다.
            final seats = [
              ..._b.seats.where((seat) => !requested.contains(seat)),
              ...requested,
            ];
            _selectSeats(seats.length > _b.people
                ? seats.skip(seats.length - _b.people)
                : seats);
          }
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['알아서', '자동', '아무', '추천', '뒤쪽'])) {
          _autoSeats();
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['좌석선택', '자리선택', '확인', '다음', '결제'])) {
          if (_b.seats.length != _b.people) {
            say('자리를 ${_b.people}개 골라 주세요.');
          } else {
            goTo(4);
          }
          return true;
        }
        return false;
      case 4:
        if (VoiceMatch.hasAny(heard, ['좌석변경', '좌석다시', '자리다시'])) {
          goBack();
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['확인', '다음', '결제'])) {
          goTo(5);
          return true;
        }
        return false;
      case 5:
        final method = _CinemaTender.fromSpeech(heard);
        if (method == null) return false;
        _chooseTender(method);
        return true;
      default:
        final method = _tender!;
        if (_phase == _TerminalPhase.ready &&
            VoiceMatch.hasAny(heard, [
              '결제수단변경',
              '수단바꾸',
              '다른수단',
              '다른결제',
              '뒤로',
              '이전',
            ])) {
          goBack();
          return true;
        }
        if (_phase == _TerminalPhase.ready && method == _CinemaTender.voucher) {
          final digits = VoiceMatch.digits(
            heard.replaceFirst(RegExp(r'^\s*(?:관람권\s*)?번호\s*'), ''),
          );
          if (digits.isNotEmpty) {
            if (digits.length == _trainingVoucher.length) {
              _setVoucher(digits);
            } else {
              say('관람권 번호 네 자리를 한 번에 말해 주세요.');
            }
            return true;
          }
        }
        final words = _phase == _TerminalPhase.takeCard
            ? const ['뽑', '빼', '수령', '확인']
            : ['확인', '결제', ...method.actionWords];
        if (!VoiceMatch.hasAny(heard.toLowerCase(), words)) return false;
        await _useTerminal();
        return true;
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
    0 when _movies?.isEmpty == true => (
      '새 미션을 선택해 주세요.',
      Center(child: Text(_missionNotice)),
      ElevatedButton(onPressed: leave, child: const Text('미션 선택으로 돌아가기')),
    ),
    0 => (_layout.movieGuide, _movieBody(), null),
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
      _missionSeats(_b.time!).isEmpty
          ? '앉을 자리를 ${_b.people}개 눌러 주세요.'
          : '미션 좌석을 선택해 주세요. ${_missionSeats(_b.time!).join(', ')}.',
      _seatBody(),
      ElevatedButton(
        onPressed: _b.seats.length == _b.people ? () => goTo(4) : null,
        child: Text(
          _b.seats.length == _b.people
              ? '${_b.seats.length}석 · 좌석선택'
              : '자리를 ${_b.people - _b.seats.length}개 더 골라 주세요',
          textAlign: TextAlign.center,
        ),
      ),
    ),
    4 => (
      '영화와 좌석, 결제 금액을 확인해 주세요.',
      _CinemaPage(
        width: 560,
        children: [
          _TicketSummary(booking: _b, date: _date, hall: _hall),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: goBack,
            icon: const Icon(Icons.event_seat_outlined),
            label: const Text('좌석 다시 고르기'),
          ),
        ],
      ),
      ElevatedButton(onPressed: () => goTo(5), child: const Text('결제 수단 선택하기')),
    ),
    5 => ('어떤 방법으로 결제하시겠어요?', _CheckoutEntrance(child: _methodBody()), null),
    _ => (
      _terminalGuide,
      _CheckoutEntrance(child: _terminalBody()),
      ElevatedButton(
        onPressed: _canOperate ? _useTerminal : null,
        child: Text(_terminalAction, textAlign: TextAlign.center),
      ),
    ),
  };

  Widget _movieBody() {
    final movies = _movies;
    if (movies == null) return const Center(child: CircularProgressIndicator());
    return _CinemaPage(
      backgroundColor: _theater,
      children: [
        Container(
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line, width: 1.2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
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
                      const _CinemaHeading('상영작 선택', dark: true),
                      const SizedBox(height: 5),
                      const Text(
                        '연습용 시간표와 요금',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        KeyedSubtree(key: ValueKey(_layout), child: _movieChoices(movies)),
        const SizedBox(height: 16),
        if (movies.any((m) => m.fromPublicData)) ...[
          const Text(
            '영화 정보 출처 · 영화진흥위원회 일별 박스오피스\n포스터 출처 · TMDB',
            style: TextStyle(color: _dim, fontSize: 15),
          ),
          const SizedBox(height: 4),
          const Text(
            'This product uses the TMDB API but is not endorsed or certified by TMDB.',
            style: TextStyle(color: _dim, fontSize: 14),
          ),
        ] else
          const Text('연습용 상영작', style: TextStyle(color: _dim, fontSize: 15)),
      ],
    );
  }

  Widget _movieChoices(List<Movie> movies) {
    if (_layout != CinemaLayout.hallBoard) {
      return _CinemaGrid(
        minWidth: 140,
        maxColumns: _layout == CinemaLayout.posterWall ? 5 : 1,
        buildCards: (width) {
          final metrics = _MovieTile.measure(context, movies, _layout, width);
          return [
            for (final movie in movies)
              _MovieTile(
                movie: movie,
                layout: _layout,
                metrics: metrics,
                onTap: () => _pickMovie(movie),
              ),
          ];
        },
      );
    }
    final halls = <int, List<Movie>>{};
    for (final movie in movies) {
      (halls[movie.hall ?? movie.rank] ??= []).add(movie);
    }
    final numbers = halls.keys.toList()..sort();
    final now = _now;
    return _CinemaGrid(
      minWidth: 250,
      maxColumns: 3,
      buildCards: (width) {
        final metrics = _MovieTile.measure(context, movies, _layout, width);
        return [
          for (final hall in numbers)
            _HallPanel(
              hall: hall,
              movies: halls[hall]!,
              metrics: metrics,
              now: now,
              onPick: _pickMovie,
            ),
        ];
      },
    );
  }

  Widget _screening() => _ScreeningHeader(
    movie: _b.movie!,
    detail:
        '$_date  ${_b.time} ~ ${_b.screening!.endLabel}\n'
        '$_hall · 2D · ${_b.screening!.priceType} 요금',
  );

  Widget _timeBody() => _CinemaPage(
    children: [
      _ScreeningHeader(
        movie: _b.movie!,
        detail: '$_date · $_hall · 2D · $_runtime',
      ),
      const SizedBox(height: 20),
      const _CinemaHeading('상영시간표'),
      const SizedBox(height: 6),
      const Text('연습용 시간표예요. 실제 결제는 진행되지 않아요.'),
      if (!_b.movie!.screenings.any(
        (show) => _b.movie!.canBook(show, _now),
      )) ...[
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text('이 영화의 모든 회차가 마감됐어요. 다른 영화나 새 시간표를 확인해 주세요.'),
        ),
        OutlinedButton(onPressed: _reload, child: const Text('새 시간표 불러오기')),
      ] else if (_timeNotice != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(_timeNotice!, style: const TextStyle(color: _wine)),
        ),
      const SizedBox(height: 12),
      _showtimeChoices(),
    ],
  );

  Widget _showtimeChoices() {
    final movie = _b.movie!;
    final now = _now;
    Widget tiles(List<CinemaScreening> shows) => _CinemaGrid(
      minWidth: 144,
      maxColumns: _layout == CinemaLayout.filmList ? 1 : 4,
      buildCards: (_) => [
        for (final show in shows)
          _ShowtimeTile(
            show: show,
            horizontal: _layout == CinemaLayout.filmList,
            freeSeats: _allSeats.length - _soldSeats(show.time).length,
            onTap: movie.canBook(show, now) ? () => _pickTime(show) : null,
          ),
      ],
    );
    if (_layout != CinemaLayout.hallBoard) return tiles(movie.screenings);
    final periods = <String, List<CinemaScreening>>{};
    final shows = movie.screenings.toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    for (final show in shows) {
      final period = switch (int.parse(show.time.substring(0, 2))) {
        < 12 => '오전',
        < 18 => '오후',
        _ => '저녁',
      };
      (periods[period] ??= []).add(show);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final period in periods.entries) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _cinemaTone(context).fill,
                border: Border.all(color: _cinemaTone(context).border),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    period.key,
                    style: const TextStyle(
                      color: _wine,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
          tiles(period.value),
        ],
      ],
    );
  }

  Widget _peopleBody() {
    final show = _b.screening!;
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
                note: won(show.adultPrice),
                value: _b.adults,
                onChanged: (v) => change(() => _b.adults = v),
              ),
              const Divider(height: 26),
              CountRow(
                label: '청소년',
                note: '만 18세 이하 · ${won(show.teenPrice)}',
                value: _b.teens,
                onChanged: (v) => change(() => _b.teens = v),
              ),
              const Divider(height: 26),
              CountRow(
                label: '경로',
                note: '만 65세 이상 · ${won(show.seniorPrice)}',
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
          style: TextStyle(fontSize: 16, color: ToneColors.mutedInk),
        ),
      ],
    );
  }

  Widget _seatBody() => _CinemaPage(
    backgroundColor: _theater,
    width: 580,
    children: [
      _CinemaHeading('$_hall 좌석 선택', dark: true),
      const SizedBox(height: 4),
      Text(
        '${_b.movie!.title} · ${_b.time} · ${_b.people}명 · ${won(_b.totalPrice)}',
        style: const TextStyle(color: _dim, fontSize: 17),
      ),
      const SizedBox(height: 16),
      if (_layout == CinemaLayout.hallBoard) ...[
        ..._seatControls(),
        const SizedBox(height: 16),
      ],
      if (_layout == CinemaLayout.filmList) ...[
        _seatLegend(),
        const SizedBox(height: 12),
      ],
      const _AuditoriumScreen(),
      const SizedBox(height: 14),
      for (final row in _rows)
        Row(
          children: [
            SizedBox(
              width: 16,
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
              if (n == CinemaSeatInventory.aisleAfter + 1) const SizedBox(width: 12),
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
            // 행 글자 너비만큼 오른쪽 여백을 두어 통로와 스크린의 중심을 맞춘다.
            const SizedBox(width: 16),
          ],
        ),
      if (_layout != CinemaLayout.filmList) ...[
        const SizedBox(height: 12),
        _seatLegend(),
      ],
      if (_layout != CinemaLayout.hallBoard) ...[
        const SizedBox(height: 18),
        ..._seatControls(),
      ],
    ],
  );

  Widget _seatLegend() => const Wrap(
    alignment: WrapAlignment.center,
    spacing: 14,
    runSpacing: 4,
    children: [
      _SeatKey(_SeatButton.available, '선택 가능'),
      _SeatKey(_gold, '선택한 좌석', mark: Icons.check),
      _SeatKey(_SeatButton.occupied, '판매 완료', mark: Icons.close),
    ],
  );

  List<Widget> _seatControls() => [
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
        foregroundColor: _gold,
        backgroundColor: _card,
        side: const BorderSide(color: _line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: _autoSeats,
      icon: const Icon(Icons.event_seat_outlined),
      label: const Text('알아서 골라 주기'),
    ),
  ];

  Widget _methodBody() => _CinemaPage(
    width: 560,
    backgroundColor: Colors.white,
    children: [
      _CheckoutAmount(_b.totalPrice, light: true),
      const SizedBox(height: 20),
      const _CinemaHeading('결제 수단 선택'),
      for (final method in _CinemaTender.values) ...[
        const SizedBox(height: 10),
        _TenderChoice(
          method: method,
          selected: _tender == method,
          onTap: _tender == null ? () => _chooseTender(method) : null,
          onAnimationEnd: _tender != method
              ? null
              : () {
                  if (mounted && step == 5 && _tender == method) goTo(6);
                },
        ),
      ],
    ],
  );

  String get _terminalGuide => switch (_phase) {
    _TerminalPhase.ready => _tender!.guide,
    _TerminalPhase.processing => _tender!.processing,
    _TerminalPhase.takeCard => '승인이 끝났어요. 카드를 뽑아 주세요.',
    _TerminalPhase.ejecting => '카드를 꺼내고 있어요.',
  };

  String get _terminalAction => switch (_phase) {
    _TerminalPhase.ready => _tender!.actionLabel,
    _TerminalPhase.processing => '처리 중',
    _TerminalPhase.takeCard => '카드 뽑기',
    _TerminalPhase.ejecting => '카드 꺼내는 중',
  };

  bool get _canOperate =>
      _phase == _TerminalPhase.takeCard ||
      (_phase == _TerminalPhase.ready &&
          (_tender != _CinemaTender.voucher ||
              _voucherDigits.length == _trainingVoucher.length));

  Widget _terminalBody() {
    final method = _tender!;
    final busy = _phase == _TerminalPhase.processing;
    return _CinemaPage(
      width: 560,
      children: [
        _CheckoutAmount(_b.totalPrice),
        const SizedBox(height: 20),
        _CinemaHeading(method.label),
        const SizedBox(height: 16),
        if (method.device case final device?)
          ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 320,
                child: PracticePaymentDevice(
                  action: device,
                  icon: method.icon,
                  scanLabel: '결제 코드',
                  inserted: busy || _phase == _TerminalPhase.takeCard,
                  busy: busy,
                  onTap: _canOperate ? _useTerminal : null,
                ),
              ),
            ),
          )
        else if (!busy) ...[
          Text(
            '연습용 관람권 번호  $_trainingVoucher',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: _wine,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _ivory,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _cinemaTone(context).border),
            ),
            child: Semantics(
              liveRegion: true,
              label: '입력한 번호',
              child: Text(
                _voucherDigits.isEmpty ? '번호 4자리' : _voucherDigits,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  color: _theater,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
          if (_voucherError)
            Semantics(
              liveRegion: true,
              child: const Text(
                '번호가 달라요. 연습용 번호 $_trainingVoucher을 다시 입력해 주세요.',
                style: TextStyle(color: _wine, fontSize: 18),
              ),
            ),
          const SizedBox(height: 8),
          NumberPad(
            onDigit: (digit) => _setVoucher('$_voucherDigits$digit'),
            onClear: () => _setVoucher(''),
            onBackspace: () {
              if (_voucherDigits.isNotEmpty) {
                _setVoucher(
                  _voucherDigits.substring(0, _voucherDigits.length - 1),
                );
              }
            },
          ),
        ] else
          const Center(
            child: _CinemaDot(Icons.confirmation_number_outlined, size: 64),
          ),
        if (busy) ...[
          const SizedBox(height: 18),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: _approvalDuration,
            builder: (_, progress, _) => LinearProgressIndicator(
              value: progress,
              color: _wine,
              backgroundColor: _cinemaTone(context).fill,
              minHeight: 8,
              semanticsLabel: method.processing,
            ),
          ),
        ],
      ],
    );
  }

  (String, Widget, Widget?) _doneStep() => (
    '입장권이 나왔어요. $_hall에서 관람해 주세요.',
    _CinemaPage(
      width: 560,
      children: [
        MissionOutcome(
          grade: _grade,
          answer: _b.answerFor(currentMission.value?.cinemaGoal),
          okText: '미션대로 예매했어요.',
          failText: '미션과 다르게 예매했어요.',
        ),
        _TicketSummary(
          booking: _b,
          date: _date,
          hall: _hall,
          ticketNumber: _ticketNumber,
          paidWith: _tender,
        ),
      ],
    ),
    ElevatedButton(onPressed: leave, child: const Text('확인')),
  );
}
