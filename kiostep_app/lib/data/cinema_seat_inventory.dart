import 'dart:math';

typedef CinemaShowKey = ({String movie, String? date, int hall, String time});

/// 한 번의 예매 연습에서 회차별 판매 좌석을 기억한다.
class CinemaSeatInventory {
  CinemaSeatInventory({Random? random}) : _random = random ?? Random();

  static const rows = ['A', 'B', 'C', 'D', 'E', 'F'];
  static const seatsPerRow = 8;
  static const aisleAfter = seatsPerRow ~/ 2;
  static final allSeats = List<String>.unmodifiable([
    for (final row in rows)
      for (var number = 1; number <= seatsPerRow; number++) '$row$number',
  ]);

  /// 한쪽에 들어갈 수 있는 일행은 중앙 통로를 사이에 두지 않는다.
  static List<String> adjacentSeats(int count, Random random) {
    RangeError.checkValueInInterval(count, 1, seatsPerRow, 'count');
    final row = rows[random.nextInt(rows.length)];
    final oneSide = count <= aisleAfter;
    final width = oneSide ? aisleAfter : seatsPerRow;
    final offset = oneSide && random.nextBool() ? aisleAfter : 0;
    final first = offset + 1 + random.nextInt(width - count + 1);
    return [for (var i = 0; i < count; i++) '$row${first + i}'];
  }

  static bool isConsecutive(List<String> seats, int count) {
    if (count < 1 ||
        count > seatsPerRow ||
        seats.length != count ||
        !allSeats.contains(seats.first)) {
      return false;
    }
    final row = seats.first[0];
    final first = int.parse(seats.first.substring(1));
    final last = first + count - 1;
    if (last > seatsPerRow ||
        (count <= aisleAfter && first <= aisleAfter && last > aisleAfter)) {
      return false;
    }
    for (var i = 1; i < count; i++) {
      if (seats[i] != '$row${first + i}') return false;
    }
    return true;
  }

  final Random _random;
  final _sales = <CinemaShowKey, Set<String>>{};

  Set<String> soldFor(
    CinemaShowKey show, {
    List<String> missionSeats = const [],
  }) {
    final sold = _sales.putIfAbsent(show, () {
      final candidates = allSeats.toList()..shuffle(_random);
      return Set<String>.unmodifiable(candidates.take(9 + _random.nextInt(5)));
    });
    if (!missionSeats.any(sold.contains)) return sold;
    return _sales[show] = Set.unmodifiable(
      sold.difference(missionSeats.toSet()),
    );
  }
}
