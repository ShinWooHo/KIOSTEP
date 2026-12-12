import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/cinema_presets.dart';
import 'package:kiostep_app/data/cinema_seat_inventory.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/common/mission_brief.dart';
import 'package:kiostep_app/screens/common/mission_select_screen.dart';
import 'package:kiostep_app/screens/common/selection_page.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, SizedBox;

CinemaScreening _show(String time, {bool available = true}) => CinemaScreening(
  time: time,
  endTime: '20:45',
  available: available,
  priceType: '일반',
  adultPrice: 12500,
  teenPrice: 8000,
  seniorPrice: 6500,
);

Movie _movie(String title, int hall, List<CinemaScreening> shows) => Movie(
  hall,
  title,
  showDate: '2099-01-02',
  hall: hall,
  fromPublicData: true,
  posterUrl: 'https://image.tmdb.org/t/p/w500/movie.jpg',
  screenings: shows,
);

class _Movies extends MissionRepository {
  List<Movie> movies = [];

  @override
  Future<(List<Movie>, List<String>)> fetchMovies() async =>
      (movies, <String>[]);
}

void main() {
  final now = DateTime.parse('2099-01-02T15:00:00+09:00');

  test('기본 미션이 예매 가능한 서로 다른 영화의 실제 회차와 요금을 사용한다', () {
    final first = _movie('첫 상영작', 2, [
      _show('14:00'),
      _show('15:05'),
      _show('16:30', available: false),
      _show('17:40'),
      _show('19:00'),
    ]);
    final second = _movie('둘째 상영작', 7, [_show('18:15')]);
    final missions = cinemaPresetMissions([first, second], now);

    expect(missions, hasLength(3));
    final solo = missions.first.cinemaGoal!;
    expect(missions.first.title, contains(first.title));
    expect(missions.first.goal, contains(first.title));
    expect(
      (solo.movie, solo.time, solo.hall, solo.showDate),
      (first.title, '17:40', 2, first.showDate),
    );
    expect((solo.adults, solo.seniors, solo.totalPrice), (1, 0, 12500));
    final couple = missions[1].cinemaGoal!;
    expect(missions[1].goal, contains(second.title));
    expect(
      (couple.movie, couple.time, couple.hall, couple.showDate),
      (second.title, '18:15', 7, second.showDate),
    );
    expect((couple.adults, couple.seniors, couple.totalPrice), (0, 2, 13000));
    expect(missions[1].timeLimitSec, 240);
    final family = missions.last.cinemaGoal!;
    expect((family.adults, family.teens, family.totalPrice), (1, 2, 28500));
    for (final mission in missions) {
      final goal = mission.cinemaGoal!;
      final people = goal.adults + goal.teens + goal.seniors;
      expect(CinemaSeatInventory.isConsecutive(goal.seats, people), isTrue);
      expect(mission.goal, contains(goal.seats.join(', ')));
      expect(
        mission.steps[mission.steps.length - 2],
        contains(goal.seats.join(', ')),
      );
      // 미션 끝에는 무엇으로 결제할지가 적혀 있다.
      expect(mission.goal, endsWith(goal.pay!.missionSentence));
      expect(mission.steps.last, goal.pay!.missionStep);
      expect(mission.hints.last, goal.pay!.missionHint);
    }
    // 영화관 미션은 결제 화면에 있는 카드 결제와 휴대폰 결제 중 하나를 정한다.
    expect(
      [for (final m in missions) m.cinemaGoal!.pay],
      [PayMethod.card, PayMethod.phone, PayMethod.card],
    );
  });

  test('영화 한 편만 상영해도 세 미션을 제공하고 상영표가 없으면 예전 영화를 노출하지 않는다', () {
    final movie = _movie('단독 상영작', 1, [_show('17:00'), _show('19:00')]);
    final missions = cinemaPresetMissions([movie], now);
    expect(missions.map((m) => m.cinemaGoal!.time), [
      '17:00',
      '19:00',
      '17:00',
    ]);
    expect(cinemaPresetMissions(builtinMovies, now), isEmpty);
    expect(
      cinemaPresetMissions([
        _movie('매진', 4, [_show('19:00', available: false)]),
      ], now),
      isEmpty,
    );
  });

  testWidgets('상영표를 다시 불러온 뒤 목록에서 선택한 회차를 미션 상세로 전달한다', (tester) async {
    voice = FakeVoiceService();
    final repository = _Movies();
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          home: MissionSelectScreen(
            type: BusinessType.cinema,
            repository: repository,
            startFlow: (_) => const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final retry = find.text('다시 불러오기');
    expect(retry, findsOneWidget);
    repository.movies = [
      _movie('새로 받은 영화', 4, [_show('19:20')]),
    ];
    await tester.tap(retry);
    await tester.pumpAndSettle();
    final row = find.byWidgetPredicate(
      (widget) => widget is SelectionText && widget.text == "'새로 받은 영화' 예매",
    );
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    final mission = tester
        .widget<MissionBrief>(find.byType(MissionBrief))
        .mission;
    expect(
      (
        mission.cinemaGoal!.movie,
        mission.cinemaGoal!.time,
        mission.cinemaGoal!.hall,
      ),
      ('새로 받은 영화', '19:20', 4),
    );
  });
}
