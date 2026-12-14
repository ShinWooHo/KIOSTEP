import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'auth_repository.dart';
import 'models.dart';

/// 승차권 사기로 산 표를 기기에 모아 둔다. "예약한 승차권 찾기"가 이 표를 날짜별로 보여 준다.
///
/// 연습하기에서 산 표와 미션하기에서 산 표를 따로 모아, 연습하기에서는 연습에서 산 표만,
/// 미션하기에서는 미션에서 산 표만 보여 준다.
/// 회원마다 따로 모으고(둘러보기는 한데 모은다), 앱을 다시 켜도 남는다.
/// 저장소를 못 쓰는 곳(테스트 등)에서는 앱을 켜 둔 동안만 기억한다.
class TrainTicketStore {
  TrainTicketStore._();

  static const String _prefsKey = 'trainTickets';

  /// 한 사람이 모아 두는 표의 최대 장수. 넘치면 오래전에 산 표부터 버린다.
  static const int _max = 30;

  /// 회원별 산 표(산 순서). 아직 읽지 않았으면 null.
  static Map<String, List<Map<String, dynamic>>>? _all;

  /// 지금 쓰는 사람. 로그인하지 않았으면 'guest'.
  static String get _owner => '${AuthRepository.current?.memberId ?? 'guest'}';

  static Future<Map<String, List<Map<String, dynamic>>>> _load() async {
    final loaded = _all;
    if (loaded != null) return loaded;
    final all = <String, List<Map<String, dynamic>>>{};
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null) {
        (jsonDecode(raw) as Map<String, dynamic>).forEach((owner, list) {
          all[owner] = [
            for (final e in list as List<dynamic>) e as Map<String, dynamic>,
          ];
        });
      }
    } catch (_) {
      // 저장소를 못 읽으면 빈 목록에서 시작한다.
    }
    return _all ??= all;
  }

  static Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(_all));
    } catch (_) {
      // 저장소를 못 써도 앱을 켜 둔 동안에는 기억한다.
    }
  }

  /// 결제를 마친 표를 모아 둔다. [mission]은 미션하기에서 산 표인지.
  static Future<void> add(TrainBookingDraft draft, {required bool mission}) async {
    if (draft.departure == null ||
        draft.arrival == null ||
        draft.date == null ||
        draft.train == null) {
      return;
    }
    final all = await _load();
    final mine = all.putIfAbsent(_owner, () => []);
    mine.add({..._toJson(draft), 'mission': mission});
    if (mine.length > _max) mine.removeRange(0, mine.length - _max);
    await _save();
  }

  /// 아직 떠나지 않은 표. 타는 날짜, 출발 시각 순서.
  /// [mission]이 true면 미션하기에서 산 표만, false면 연습하기에서 산 표만 돌려준다.
  static Future<List<TrainBookingDraft>> upcoming({
    required bool mission,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final today = DateTime(clock.year, clock.month, clock.day);
    final nowText =
        '${clock.hour.toString().padLeft(2, '0')}:${clock.minute.toString().padLeft(2, '0')}';
    final all = await _load();
    final list = <TrainBookingDraft>[];
    for (final json in all[_owner] ?? const <Map<String, dynamic>>[]) {
      if ((json['mission'] as bool? ?? false) != mission) continue;
      final d = _fromJson(json);
      if (d == null) continue;
      final date = d.date!;
      if (date.isBefore(today)) continue;
      if (date == today && d.train!.departTime.compareTo(nowText) <= 0) continue;
      list.add(d);
    }
    list.sort((a, b) {
      final byDate = a.date!.compareTo(b.date!);
      return byDate != 0
          ? byDate
          : a.train!.departTime.compareTo(b.train!.departTime);
    });
    return list;
  }

  /// 기억해 둔 것을 잊는다(테스트에서 쓴다). 기기에 저장된 것은 그대로다.
  static void reset() => _all = null;

  static Map<String, dynamic> _station(Station s) => {'id': s.id, 'name': s.name};

  static Map<String, dynamic> _toJson(TrainBookingDraft d) {
    final t = d.train!;
    final date = d.date!;
    return {
      'dep': _station(d.departure!),
      'arr': _station(d.arrival!),
      'date': [date.year, date.month, date.day],
      'adults': d.adults,
      'children': d.children,
      'seniors': d.seniors,
      'seat': d.seatClass.name,
      'pay': d.payMethod?.code,
      'train': {
        'id': t.id,
        'type': t.type,
        'number': t.number,
        'departTime': t.departTime,
        'arriveTime': t.arriveTime,
        'adultPrice': t.adultPrice,
        'arrivesNextDay': t.arrivesNextDay,
      },
    };
  }

  /// 저장해 둔 표를 읽는다. 읽을 수 없는 것은 null.
  static TrainBookingDraft? _fromJson(Map<String, dynamic> json) {
    try {
      Station station(Object? v) {
        final m = v as Map<String, dynamic>;
        return Station(id: m['id'] as String, name: m['name'] as String);
      }

      final date = (json['date'] as List<dynamic>).cast<int>();
      final t = json['train'] as Map<String, dynamic>;
      final train = Train(
        id: t['id'] as String,
        type: t['type'] as String,
        number: t['number'] as String,
        departTime: t['departTime'] as String,
        arriveTime: t['arriveTime'] as String,
        adultPrice: t['adultPrice'] as int,
        // 이미 산 표라서 남은 자리는 뜻이 없다.
        seatsLeft: 1,
        arrivesNextDay: t['arrivesNextDay'] as bool? ?? false,
      );
      return TrainBookingDraft()
        ..departure = station(json['dep'])
        ..arrival = station(json['arr'])
        ..date = DateTime(date[0], date[1], date[2])
        ..kind = train.isFast ? TrainKind.fast : TrainKind.normal
        ..adults = json['adults'] as int
        ..children = json['children'] as int
        ..seniors = json['seniors'] as int
        ..train = train
        ..seatClass = SeatClass.values.byName(json['seat'] as String)
        ..payMethod = PayMethod.byCode(json['pay']);
    } catch (_) {
      return null;
    }
  }
}
