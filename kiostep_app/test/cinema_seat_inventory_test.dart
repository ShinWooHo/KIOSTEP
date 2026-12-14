import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/cinema_seat_inventory.dart';

void main() {
  const show = (movie: '테스트 영화', date: '2026-12-11', hall: 3, time: '19:00');

  test('모든 회차에서 미션 좌석은 남겨 두고 같은 예매에서는 판매 좌석이 바뀌지 않는다', () {
    for (var seed = 0; seed < 50; seed++) {
      final inventory = CinemaSeatInventory(random: Random(seed));
      const targets = ['F2', 'F3', 'F4'];
      final sold = inventory.soldFor(show, missionSeats: targets);
      expect(sold, isNotEmpty);
      expect(sold.intersection(targets.toSet()), isEmpty);
      expect(CinemaSeatInventory.allSeats.toSet().containsAll(sold), isTrue);
      final later = (
        movie: show.movie,
        date: show.date,
        hall: show.hall,
        time: '21:00',
      );
      inventory.soldFor(later);
      expect(inventory.soldFor(show, missionSeats: targets), same(sold));
    }
  });

  test('다른 회차나 새 연습에 들어가면 판매 좌석을 새로 정한다', () {
    const later = (movie: '테스트 영화', date: '2026-12-11', hall: 3, time: '21:00');
    final inventory = CinemaSeatInventory(random: Random(1));
    final first = inventory.soldFor(show);
    expect(inventory.soldFor(later), isNot(equals(first)));
    final updated = inventory.soldFor(show, missionSeats: [first.first]);
    expect(updated.contains(first.first), isFalse);
    final newBooking = CinemaSeatInventory(random: Random(2));
    expect(newBooking.soldFor(show), isNot(equals(first)));
  });

  test('1~8명 모두 같은 줄의 연속된 좌석을 받고 작은 일행은 통로 한쪽에 앉는다', () {
    final random = Random(456);
    for (var count = 1; count <= 8; count++) {
      for (var i = 0; i < 60; i++) {
        final seats = CinemaSeatInventory.adjacentSeats(count, random);
        expect(seats.length, count);
        expect(CinemaSeatInventory.isConsecutive(seats, count), isTrue);
        final row = seats.first[0];
        final first = int.parse(seats.first.substring(1));
        expect(seats, [for (var n = first; n < first + count; n++) '$row$n']);
        if (count <= 4) expect(first >= 5 || first + count - 1 <= 4, isTrue);
      }
    }
    expect(CinemaSeatInventory.isConsecutive(['C1', 'C2', 'C3'], 3), isTrue);
    expect(CinemaSeatInventory.isConsecutive(['F2', 'F3', 'F4'], 3), isTrue);
    expect(CinemaSeatInventory.isConsecutive(['C1', 'C3'], 2), isFalse);
    expect(CinemaSeatInventory.isConsecutive(['C2', 'D3'], 2), isFalse);
    expect(CinemaSeatInventory.isConsecutive(['C4', 'C5'], 2), isFalse);
    expect(CinemaSeatInventory.isConsecutive(['F1', 'F1'], 2), isFalse);
    expect(CinemaSeatInventory.isConsecutive(['H1'], 1), isFalse);
    expect(CinemaSeatInventory.isConsecutive([], 0), isFalse);
  });
}
