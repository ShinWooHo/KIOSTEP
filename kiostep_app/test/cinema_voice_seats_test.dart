import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/cinema_seat_voice.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/screens/cinema/cinema_kiosk.dart';
import 'package:material_ui/material_ui.dart'
    show AlertDialog, MaterialApp, Size;

class _SeatVoice extends FakeVoiceService {
  String next = '';

  @override
  Future<String?> listen({void Function(String)? onPartial}) async => next;
}

class _Movies extends MissionRepository {
  @override
  Future<(List<Movie>, List<String>)> fetchMovies() async =>
      (const [Movie(1, '연습 영화')], builtinShowTimes);
}

void main() {
  test('붙여 쓴 좌석과 한국어 발음에서 좌석 전체를 순서대로 읽는다', () {
    expect(cinemaSeatsFromSpeech('c1c2'), ['C1', 'C2']);
    expect(cinemaSeatsFromSpeech('c1C2c3'), ['C1', 'C2', 'C3']);
    expect(cinemaSeatsFromSpeech('F2 F3 F4'), ['F2', 'F3', 'F4']);
    expect(cinemaSeatsFromSpeech('씨일씨이씨삼'), ['C1', 'C2', 'C3']);
    expect(cinemaSeatsFromSpeech('에프 열 2번, 에프 삼 번, 에프 사 번으로 해줘'), [
      'F2',
      'F3',
      'F4',
    ]);
    expect(cinemaSeatsFromSpeech('C-1, c1 그리고 C-2'), ['C1', 'C2']);
    expect(cinemaSeatsFromSpeech('C11C2'), ['C11', 'C2']);
    expect(cinemaSeatsFromSpeech('다시 한 번'), isEmpty);
  });

  test('숫자로 받아쓴 E열과 E로 받아쓴 2번을 위치에 따라 구분한다', () {
    for (var column = 1; column <= 8; column++) {
      expect(cinemaSeatsFromSpeech('2$column'), ['E$column']);
    }
    for (final row in ['A', 'B', 'C', 'D', 'E', 'F']) {
      for (final words in ['${row}2', '$row 이', '${row}E', '$row E번']) {
        expect(cinemaSeatsFromSpeech(words), ['${row}2'], reason: words);
      }
    }
    for (final words in ['E6', '2 6', '2열 6번', '이 육', '2 육']) {
      expect(cinemaSeatsFromSpeech(words), ['E6'], reason: words);
    }
    expect(cinemaSeatsFromSpeech('이 열 이 번'), ['E2']);
    expect(cinemaSeatsFromSpeech('에이 이 번'), ['A2']);
    expect(cinemaSeatsFromSpeech('A2E6'), ['A2', 'E6']);
    expect(cinemaSeatsFromSpeech('AE, 22, 26 그리고 C2'), [
      'A2',
      'E2',
      'E6',
      'C2',
    ]);
    expect(cinemaSeatsFromSpeech('22 E2 26 E6'), ['E2', 'E6']);
    expect(cinemaSeatsFromSpeech('A E6'), ['E6']);
    expect(cinemaSeatsFromSpeech('C26'), ['C26']);
    expect(cinemaSeatsFromSpeech('A 26'), ['A26']);
    for (final words in ['2번', '26명', '126', '2026', '다시 한 번']) {
      expect(cinemaSeatsFromSpeech(words), isEmpty, reason: words);
    }
  });

  testWidgets('연결된 좌석 발화는 함께 선택하고 매진·인원 초과는 기존 선택을 보존한다', (tester) async {
    final previousVoice = voice;
    final microphone = _SeatVoice();
    voice = microphone;
    addTearDown(() => voice = previousVoice);
    tester.view.physicalSize = const Size(850, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          home: CinemaKiosk(
            repository: _Movies(),
            now: () => DateTime.utc(2026, 12, 7, 0),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> say(String words) async {
      microphone.next = words;
      await tester.tap(find.byTooltip('말로 하기'));
      await tester.pumpAndSettle();
    }

    await say('연습 영화');
    await say('10시 20분');
    await say('일반 3명');
    await say('다음');
    String seatName(Finder seat) =>
        tester.getSemantics(seat).label.split(' ').first;
    final available = find.bySemanticsLabel(RegExp(r'^[A-F][1-8] 자리$'));
    final free = [for (var i = 0; i < 4; i++) seatName(available.at(i))];
    final occupied = find.bySemanticsLabel(RegExp(r'^[A-F][1-8] 자리, 팔린 자리$'));
    final sold = [seatName(occupied.first), seatName(occupied.at(1))];
    await say(free.first);

    Future<void> checkSoldAlert(
      String words,
      List<String> expectedSeats,
    ) async {
      await say(words);
      final dialog = find.byType(AlertDialog);
      Finder inDialog(Finder finder) =>
          find.descendant(of: dialog, matching: finder);
      expect(inDialog(find.text('판매된 좌석입니다')), findsOneWidget);
      for (final seat in expectedSeats) {
        expect(inDialog(find.textContaining(seat)), findsOneWidget);
      }
      expect(inDialog(find.textContaining(free[1])), findsNothing);
      await tester.tap(inDialog(find.text('확인')));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(find.text(free.first), findsOneWidget);
      expect(find.text('자리를 2개 더 골라 주세요'), findsOneWidget);
    }

    await checkSoldAlert(sold.first, [sold.first]);
    await checkSoldAlert('${free[1]}${sold.join()}', sold);
    await say(free.take(4).join());
    expect(find.text('자리를 2개 더 골라 주세요'), findsOneWidget);
    await say('뒤쪽 ${free.take(3).join().toLowerCase()}');
    expect(find.text(free.take(3).join('  ·  ')), findsOneWidget);
    expect(find.text('3석 · 좌석선택'), findsOneWidget);
    await say('결제');
    expect(find.text('예매 내역 확인'), findsOneWidget);
    await say('다음');
    expect(find.text('카드 결제'), findsOneWidget);
  });
}
