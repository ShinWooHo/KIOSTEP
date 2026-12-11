import 'package:material_ui/material_ui.dart';

import '../../core/voice_match.dart';
import '../../data/extra_missions.dart';
import '../../data/mission_models.dart';
import '../../data/mission_repository.dart';
import '../../widgets/step_kiosk.dart';

/// 공항 셀프 체크인 키오스크 연습.
///
/// 출발편은 인천국제공항공사 여객편 운항현황 공공데이터를 서버가 받아 준 것이다.
/// 다른 업종과 다른 점은 돈을 내지 않는다는 것이다. 표는 이미 샀고, 여기서는
/// 여권으로 본인을 확인하고 → 내 항공편을 찾고 → 자리(창가·통로)를 고르고 →
/// 부칠 짐 수와 부칠 수 없는 물건을 확인한 뒤 → 탑승권을 뽑는다.
class AirportKiosk extends StatefulWidget {
  const AirportKiosk({super.key, this.repository});

  /// 테스트에서 가짜 서버를 넣을 때 쓴다.
  final MissionRepository? repository;

  @override
  State<AirportKiosk> createState() => _AirportKioskState();
}

class _AirportKioskState extends State<AirportKiosk> with StepKiosk {
  static const _labels = ['조회', '항공편', '좌석', '수하물', '확인'];
  static const _color = Color(0xFF0B4F8A);

  /// 자리 배치: 21~28번 줄, 한 줄은 A B C | 통로 | D E F.
  static const _firstRow = 21;
  static const _rowCount = 8;
  static const _cols = ['A', 'B', 'C', 'D', 'E', 'F'];

  final CheckIn _c = CheckIn();
  List<Flight>? _flights;
  bool _scanning = false;
  MissionGrade? _grade;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var flights = await (widget.repository ?? MissionRepository()).fetchFlights();
    // 미션의 항공편이 오늘 목록에 없으면(앱에 넣어 둔 미션을 할 때) 목록에 더해 고를 수 있게 한다.
    final goal = currentMission.value?.airportGoal;
    if (goal != null && !flights.any((f) => f.flightId == goal.flightId)) {
      Flight? known;
      for (final f in builtinFlights) {
        if (f.flightId == goal.flightId) known = f;
      }
      flights = [
        known ?? Flight(goal.flightId, '', goal.destination, '12:00'),
        ...flights,
      ];
    }
    if (mounted) setState(() => _flights = flights);
  }

  /// 여권을 올려놓으면 잠깐 읽는 시늉을 하고 항공편 목록으로 넘어간다.
  Future<void> _scanPassport() async {
    if (_scanning) return;
    say('여권을 읽고 있어요. 잠시만 기다려 주세요.');
    setState(() => _scanning = true);
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    _scanning = false;
    say('여권을 확인했어요. 타실 항공편을 골라 주세요.');
    goTo(1);
  }

  void _pickFlight(Flight f) {
    say('${f.destination} 가는 ${f.flightId}편을 선택했어요.');
    _c
      ..flight = f
      ..seat = null;
    goTo(2);
  }

  /// 이미 다른 사람이 고른 자리. 항공편에 따라 달라지되 같은 편이면 늘 같다(연습용).
  bool _taken(String seat) {
    final key = '${_c.flight?.flightId}$seat';
    return key.codeUnits.fold<int>(11, (h, c) => (h * 33 + c) & 0xFFFF) % 3 == 0;
  }

  List<String> get _allSeats => [
    for (var r = 0; r < _rowCount; r++)
      for (final col in _cols) '${_firstRow + r}$col',
  ];

  void _pickSeat(String seat) {
    setState(() => _c.seat = seat);
    say('$seat, ${seatKindName(seatKind(seat))}를 골랐어요.');
  }

  /// 말로 "창가 자리": 그 위치의 비어 있는 첫 자리를 고른다.
  bool _pickSeatOfKind(String kind) {
    for (final s in _allSeats) {
      if (!_taken(s) && seatKind(s) == kind) {
        _pickSeat(s);
        return true;
      }
    }
    say('${seatKindName(kind)}가 남아 있지 않아요.');
    return true;
  }

  void _print() {
    final mission = currentMission.value;
    final grade = mission == null
        ? null
        : gradeAirportMission(mission, _c, missionElapsedSec);
    setState(() {
      _grade = grade;
      finished = true;
    });
    say('탑승권이 나왔어요. 탑승구와 탑승 시각을 확인해 주세요.');
  }

  // ───────────── 말로 하기 ─────────────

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
        if (VoiceMatch.hasAny(heard, ['체크인', '여권', '스캔', '올려', '시작'])) {
          await _scanPassport();
          return true;
        }
        return false;
      case 1:
        final flights = _flights ?? const <Flight>[];
        // 편명("KE703")이 먼저, 없으면 가는 곳("도쿄").
        final text = heard.replaceAll(RegExp(r'\s+'), '').toUpperCase();
        for (final f in flights) {
          if (text.contains(f.flightId.toUpperCase())) {
            _pickFlight(f);
            return true;
          }
        }
        final names = [for (final f in flights) f.destination.split('/').first];
        final i = VoiceMatch.bestName(heard, names);
        if (i < 0) return false;
        _pickFlight(flights[i]);
        return true;
      case 2:
        if (VoiceMatch.hasAny(heard, ['창가', '창문'])) return _pickSeatOfKind('window');
        if (VoiceMatch.hasAny(heard, ['통로', '복도'])) return _pickSeatOfKind('aisle');
        final m = RegExp(r'(\d{2})\s*([A-Fa-f])').firstMatch(heard);
        if (m != null) {
          final name = '${m.group(1)}${m.group(2)!.toUpperCase()}';
          if (_allSeats.contains(name) && !_taken(name)) {
            _pickSeat(name);
          } else {
            say('$name 자리는 고를 수 없어요.');
          }
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['확인', '다음'])) {
          if (_c.seat == null) {
            say('먼저 자리를 골라 주세요.');
          } else {
            goTo(3);
          }
          return true;
        }
        return false;
      case 3:
        if (VoiceMatch.hasAny(heard, ['없어', '없음', '없습', '안부'])) {
          setState(() => _c.bags = 0);
          say('부칠 짐이 없어요.');
          return true;
        }
        final n = VoiceMatch.quantity(heard);
        if (n != null && n <= 2) {
          setState(() => _c.bags = n);
          say('부칠 짐 $n개로 했어요.');
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['동의', '없어요', '알겠', '읽었'])) {
          setState(() => _c.agreed = true);
          say('부칠 수 없는 물건 안내를 확인했어요.');
          return true;
        }
        if (VoiceMatch.hasAny(heard, ['확인', '다음'])) {
          if (!_c.agreed) {
            setState(() => _c.agreed = true);
            say('부칠 수 없는 물건 안내를 확인했어요. 다음으로 가요.');
          }
          goTo(4);
          return true;
        }
        return false;
      default:
        if (VoiceMatch.hasAny(heard, ['출력', '탑승권', '뽑', '확인', '맞아'])) {
          _print();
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
      brand: '셀프 체크인',
      icon: Icons.flight_takeoff,
      color: _color,
      labels: _labels,
      guide: guide,
      body: body,
      bottom: bottom,
      onVoice: _onVoice,
    );
  }

  (String, Widget, Widget?) _stepView() => switch (step) {
    0 => (
      _scanning ? '여권을 읽고 있어요. 잠시만 기다려 주세요.' : '여권의 사진이 있는 쪽을 펼쳐 올려놓아 주세요.',
      _passportBody(),
      null,
    ),
    1 => ('타실 항공편을 눌러 주세요.', _flightBody(), null),
    2 => (
      '앉을 자리를 눌러 주세요. 창가는 양쪽 끝, 통로는 가운데 길 옆이에요.',
      _seatBody(),
      ElevatedButton(
        onPressed: _c.seat == null ? null : () => goTo(3),
        child: Text(
          _c.seat == null
              ? '자리를 골라 주세요'
              : '${_c.seat} ${seatKindName(seatKind(_c.seat!))} · 다음',
        ),
      ),
    ),
    3 => (
      '부칠 짐이 몇 개인가요? 부칠 수 없는 물건도 확인해 주세요.',
      _bagBody(),
      ElevatedButton(
        onPressed: _c.agreed ? () => goTo(4) : null,
        child: Text(_c.agreed ? '다음' : '아래 안내를 읽고 확인해 주세요'),
      ),
    ),
    _ => (
      '내용이 맞는지 보고 탑승권을 뽑아 주세요.',
      _confirmBody(),
      ElevatedButton(onPressed: _print, child: const Text('탑승권 출력')),
    ),
  };

  Widget _passportBody() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        KioskCard(
          onTap: _scanning ? null : _scanPassport,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
          child: Column(
            children: [
              Icon(
                _scanning ? Icons.document_scanner : Icons.menu_book,
                size: 84,
                color: _color,
              ),
              const SizedBox(height: 12),
              Text(
                _scanning ? '여권을 읽는 중…' : '여권 올려놓기',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                _scanning ? '움직이지 말고 기다려 주세요' : '누르면 여권을 올려놓은 것으로 해요 (연습)',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, color: Colors.black54),
              ),
              if (_scanning) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(minHeight: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFE6EEF6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Text(
            '표는 이미 사셨죠? 여기서는 자리를 정하고 탑승권을 뽑아요. 돈은 내지 않아요.',
            style: TextStyle(fontSize: 19, height: 1.45),
          ),
        ),
      ],
    );
  }

  Widget _flightBody() {
    final flights = _flights;
    if (flights == null) return const Center(child: CircularProgressIndicator());
    final public = flights.any((f) => f.fromPublicData);
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text(
          public
              ? '오늘 인천공항에서 떠나는 항공편이에요 (인천국제공항공사 운항현황)'
              : '오늘 떠나는 항공편이에요 (연습용 목록)',
          style: const TextStyle(fontSize: 17, color: Colors.black54),
        ),
        const SizedBox(height: 10),
        for (final f in flights) ...[
          KioskCard(
            onTap: () => _pickFlight(f),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.destination,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${f.flightId} · ${f.airline}',
                        style: const TextStyle(fontSize: 18, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                Text(
                  f.departTime,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: _color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  /// 비행기 자리 배치도. 왼쪽 세 자리, 가운데 통로, 오른쪽 세 자리.
  Widget _seatBody() {
    Widget seat(String name) {
      final taken = _taken(name);
      final picked = _c.seat == name;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: AspectRatio(
            aspectRatio: 1,
            child: Semantics(
              label: '$name ${seatKindName(seatKind(name))}${taken ? ', 고를 수 없음' : ''}',
              selected: picked,
              button: true,
              enabled: !taken,
              child: Material(
                color: taken
                    ? const Color(0xFFD5DAE1)
                    : (picked ? _color : Colors.white),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: taken ? const Color(0xFFD5DAE1) : _color,
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: taken ? null : () => _pickSeat(name),
                  child: Center(
                    child: taken || picked
                        ? Icon(
                            taken ? Icons.close : Icons.check,
                            color: taken ? const Color(0xff455260) : Colors.white,
                          )
                        : Text(
                            name.substring(name.length - 1),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _color,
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

    const small = TextStyle(fontSize: 14, color: Colors.black54);
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Row(
          children: [
            SizedBox(width: 30),
            Expanded(
              flex: 3,
              child: Text('창가 ← → 통로', textAlign: TextAlign.center, style: small),
            ),
            SizedBox(width: 26),
            Expanded(
              flex: 3,
              child: Text('통로 ← → 창가', textAlign: TextAlign.center, style: small),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < _rowCount; r++)
          Row(
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  '${_firstRow + r}',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              for (final col in _cols) ...[
                if (col == 'D')
                  const SizedBox(
                    width: 26,
                    child: Text('길', textAlign: TextAlign.center, style: small),
                  ),
                seat('${_firstRow + r}$col'),
              ],
            ],
          ),
        const SizedBox(height: 10),
        const Text(
          '✓는 내가 고른 자리, ×는 이미 배정된 자리예요.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _bagBody() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KioskCard(
          child: CountRow(
            label: '부칠 짐',
            note: '비행기 짐칸에 싣는 큰 가방',
            value: _c.bags,
            max: 2,
            onChanged: (v) {
              setState(() => _c.bags = v);
              say(v == 0 ? '부칠 짐이 없어요.' : '부칠 짐 $v개.');
            },
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4DC),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Text(
            '부치는 짐에 넣으면 안 되는 물건\n'
            '· 보조 배터리, 라이터, 전자담배\n'
            '· 불이 붙기 쉬운 스프레이나 가스\n'
            '이런 물건은 들고 타는 가방에 넣어 주세요.',
            style: TextStyle(fontSize: 19, height: 1.5, color: Color(0xFF3D2E00)),
          ),
        ),
        const SizedBox(height: 10),
        KioskCard(
          selected: _c.agreed,
          onTap: () {
            setState(() => _c.agreed = !_c.agreed);
            if (_c.agreed) say('부칠 수 없는 물건 안내를 확인했어요.');
          },
          child: Row(
            children: [
              Icon(
                _c.agreed ? Icons.check_box : Icons.check_box_outline_blank,
                size: 36,
                color: _color,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  '위 물건이 부칠 짐에 없어요',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _confirmBody() {
    final f = _c.flight!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KioskCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '인천 → ${f.destination}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const Divider(height: 22),
              _row('항공편', '${f.flightId} · ${f.airline}'),
              _row('출발', '오늘 ${f.departTime}'),
              _row('자리', '${_c.seat} (${seatKindName(seatKind(_c.seat!))})'),
              _row('부칠 짐', _c.bags == 0 ? '없음' : '${_c.bags}개'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => goTo(2),
          child: const Text('자리 다시 고르기'),
        ),
      ],
    );
  }

  (String, Widget, Widget?) _doneStep() {
    final f = _c.flight!;
    final goal = currentMission.value?.airportGoal;
    return (
      '탑승권이 나왔어요. ${_c.bags > 0 ? '짐은 옆 수하물 창구에서 부쳐 주세요.' : '바로 출국장으로 가시면 돼요.'}',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MissionOutcome(
            grade: _grade,
            answer: goal == null ? null : _c.answerFor(goal),
            okText: '미션대로 체크인했어요.',
            failText: '미션과 다르게 체크인했어요.',
          ),
          KioskCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '탑승권 (연습)',
                  style: TextStyle(fontSize: 17, color: Colors.black54),
                ),
                const SizedBox(height: 6),
                Text(
                  '인천 → ${f.destination}',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${f.flightId} · ${f.airline}',
                  style: const TextStyle(fontSize: 19, color: Colors.black54),
                ),
                const Divider(height: 22),
                Row(
                  children: [
                    Expanded(child: _big('탑승구', f.gate.isEmpty ? '전광판 확인' : f.gate)),
                    Expanded(child: _big('탑승 시작', f.boardingTime)),
                    Expanded(child: _big('자리', _c.seat ?? '')),
                  ],
                ),
                const Divider(height: 22),
                _row('출발', '오늘 ${f.departTime}'),
                _row('터미널', f.terminal.isEmpty ? '안내판 확인' : f.terminal),
                _row('부칠 짐', _c.bags == 0 ? '없음' : '${_c.bags}개 (창구에서 부치기)'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            '탑승구에는 탑승 시작 시각까지 가 계세요. 출발 10분 전에 문이 닫혀요.',
            style: TextStyle(fontSize: 18, height: 1.45),
          ),
        ],
      ),
      ElevatedButton(onPressed: leave, child: const Text('확인')),
    );
  }

  Widget _big(String label, String value) => Column(
    children: [
      Text(label, style: const TextStyle(fontSize: 16, color: Colors.black54)),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: _color,
          ),
        ),
      ),
    ],
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 82,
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
