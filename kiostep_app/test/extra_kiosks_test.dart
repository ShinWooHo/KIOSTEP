import 'dart:async';
import 'dart:ui' show Rect, Size;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/widgets.dart' show Alignment, AssetImage, BoxFit, Image,
    ImageInfo, NetworkImage, OneFrameImageStreamCompleter, RawImage, Semantics, TextSelection, imageCache;
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/mock/mock_missions.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/airport/airport_kiosk.dart';
import 'package:kiostep_app/screens/cinema/cinema_kiosk.dart';
import 'package:kiostep_app/screens/common/settings_screen.dart';
import 'package:kiostep_app/screens/fastfood/fastfood_kiosk.dart';
import 'package:material_ui/material_ui.dart'
    show ColoredBox, Colors, MaterialApp, MediaQuery, Slider, Text, TextScaler, ValueKey, Widget;

/// 마이크를 누르면 정해 둔 말을 들은 것으로 한다.
class _SpeakingVoice extends FakeVoiceService {
  String? next;

  @override
  Future<String?> listen({void Function(String)? onPartial}) async => next;
}

Mission _mock(String id) => MockMissions.all.firstWhere((m) => m.id == id);

DateTime _mondayMorning() => DateTime.utc(2026, 12, 7, 1); // 한국 10:00

class _ScheduledCinema extends MissionRepository {
  @override
  Future<(List<Movie>, List<String>)> fetchMovies() async => (
    [
      Movie.fromJson({
        'rank': 3,
        'title': '명량',
        'source': 'builtin',
        'showDate': '2026-12-07',
        'runtimeMinutes': 98,
        'runtimeEstimated': false,
        'hall': 4,
        'screenings': [
          for (final (time, end, available) in [
            ('09:40', '11:18', true),
            ('12:00', '13:38', false),
            ('14:00', '15:38', true),
          ])
            {
              'time': time,
              'endTime': end,
              'available': available,
              'priceType': '일반',
              'adultPrice': 12000,
              'teenPrice': 9500,
              'seniorPrice': 7000,
            },
        ],
      }),
    ],
    builtinShowTimes,
  );
}

class _CinemaRepository extends MissionRepository {
  @override
  Future<(List<Movie>, List<String>)> fetchMovies() async => (
    [
      const Movie(7, '포스터 없음', fromPublicData: true),
      Movie.fromJson({
        'rank': 8,
        'title': '상영작',
        'source': 'kobis',
        'posterUrl': 'https://image.tmdb.org/t/p/w500/test.jpg',
      }),
    ],
    builtinShowTimes,
  );
}

class _PosterMovies extends MissionRepository {
  _PosterMovies(this.movies);
  final List<Movie> movies;

  @override
  Future<(List<Movie>, List<String>)> fetchMovies() async => (movies, builtinShowTimes);
}

Finder _posterFrame(int rank) => find.byKey(ValueKey('cinema-poster-$rank'));

/// 패스트푸드·영화관·공항 키오스크와 설정의 음성 조절.
/// 화면은 작은 휴대폰(가로 384dp, 글씨 크게)으로 열어 넘침도 함께 본다.
void main() {
  late _SpeakingVoice speaking;
  late AppSettings settings;

  Future<void> open(
    WidgetTester tester,
    Widget screen, {
    Mission? mission,
    Size size = const Size(384, 832),
    double scale = 1,
    bool classicUi = false,
  }) async {
    speaking = _SpeakingVoice();
    voice = speaking;
    settings = AppSettings(classicUi: classicUi);
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(() {
      AuthRepository.current = null;
      endMission();
    });
    if (mission != null) startMission(mission);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: settings,
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f.first);
    await tester.pumpAndSettle();
    await tester.tap(f.first);
    await tester.pumpAndSettle();
  }

  Future<void> say(WidgetTester tester, String words) async {
    speaking.next = words;
    await tester.tap(find.byTooltip('말로 하기'));
    await tester.pumpAndSettle();
  }

  group('패스트푸드', () {
    /// 빅맥 세트를 담고 결제까지 간다. [large]면 "라지로 키울까요?"에 "네"를 누른다.
    /// 결제는 [pay] 단추로 한다(이 미션은 휴대폰 결제가 정답이다).
    Future<void> orderBigMacSet(
      WidgetTester tester, {
      required bool large,
      String pay = '휴대폰 결제',
    }) async {
      // 미션은 가게(맥도날드)가 정해져 있어 가게 고르기를 건너뛴다.
      expect(find.text('맥도날드'), findsWidgets);
      await tap(tester, find.text('매장에서\n식사'));
      await tap(tester, find.text('빅맥'));
      await tap(tester, find.text('세트'));
      await tap(tester, find.text('7,500원 담기')); // 사이드·음료는 그대로
      expect(find.text('라지 세트로 바꾸시겠어요?'), findsOneWidget);
      await tap(tester, find.text(large ? '네, 크게' : '아니요, 그대로'));
      await tap(tester, find.textContaining('주문하기'));
      await tap(tester, find.textContaining('결제하기'));
      // 결제 수단은 카드·휴대폰·쿠폰 세 가지다.
      expect(find.text('카드 결제'), findsOneWidget);
      expect(find.text('휴대폰 결제'), findsOneWidget);
      expect(find.text('쿠폰 사용'), findsOneWidget);
      await tap(tester, find.text(pay));
      // 결제 수단만 눌러서는 주문이 끝나지 않는다. 결제기 창에서 꽂거나 대야 한다.
      expect(find.text('주문 번호'), findsNothing);
      final device = find.byKey(const ValueKey('pay-device'));
      await tester.tap(device);
      await tester.pumpAndSettle();
      if (pay == '카드 결제') {
        // 카드는 결제가 끝나면 다시 뽑아야 한다.
        expect(find.text('결제가 끝났어요. 카드를 뽑아 주세요.'), findsOneWidget);
        expect(find.text('주문 번호'), findsNothing);
        await tester.tap(device);
        await tester.pumpAndSettle();
      }
    }

    testWidgets('세트를 그대로 담고 라지 권유를 거절하면 미션 성공', (tester) async {
      await open(tester, const FastfoodKiosk(), mission: _mock('fast2'));
      await orderBigMacSet(tester, large: false);
      expect(find.text('미션 성공!'), findsOneWidget);
      expect(find.text('주문 번호'), findsOneWidget);
      expect(find.textContaining('휴대폰 7,500원'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('주문이 맞아도 미션과 다른 결제 수단으로 내면 미션 실패로 알려 준다', (tester) async {
      await open(tester, const FastfoodKiosk(), mission: _mock('fast2'));
      await orderBigMacSet(tester, large: false, pay: '카드 결제');
      expect(find.text('미션 성공!'), findsNothing);
      expect(find.textContaining('결제는 휴대폰으로 해야 해요. (고른 것: 카드 결제)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('결제기 창에서 결제 취소를 누르면 결제 수단을 다시 고를 수 있다', (tester) async {
      await open(tester, const FastfoodKiosk(), mission: _mock('fast2'));
      await tap(tester, find.text('매장에서\n식사'));
      await tap(tester, find.text('빅맥'));
      await tap(tester, find.text('세트'));
      await tap(tester, find.text('7,500원 담기'));
      await tap(tester, find.text('아니요, 그대로'));
      await tap(tester, find.textContaining('주문하기'));
      await tap(tester, find.textContaining('결제하기'));
      // 쿠폰을 눌렀다가 취소하고, 휴대폰 결제로 다시 고른다.
      await tap(tester, find.text('쿠폰 사용'));
      expect(find.text('쿠폰 사용 · 7,500원'), findsOneWidget);
      expect(
        find.text('휴대폰에 쿠폰 바코드를 띄우고, 빨간 불빛이 나오는 스캐너에 비춰 주세요.'),
        findsOneWidget,
      );
      await tap(tester, find.text('결제 취소'));
      expect(find.text('주문 번호'), findsNothing);
      await tap(tester, find.text('휴대폰 결제'));
      expect(
        find.text('휴대폰에서 결제 앱을 켜고, 결제기의 표시에 휴대폰을 대 주세요.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('pay-device')));
      await tester.pumpAndSettle();
      expect(find.text('미션 성공!'), findsOneWidget);
      expect(find.textContaining('휴대폰 7,500원'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('결제 수단을 말로 고르면 결제기 동작이 저절로 이어진다', (tester) async {
      await open(tester, const FastfoodKiosk(), mission: _mock('fast2'));
      await tap(tester, find.text('매장에서\n식사'));
      await tap(tester, find.text('빅맥'));
      await tap(tester, find.text('세트'));
      await tap(tester, find.text('7,500원 담기'));
      await tap(tester, find.text('아니요, 그대로'));
      await tap(tester, find.textContaining('주문하기'));
      await say(tester, '결제할게요');
      await say(tester, '삼성페이로 할게요');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('미션 성공!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('권하는 대로 라지 세트로 키우면 미션 실패로 알려 준다', (tester) async {
      await open(tester, const FastfoodKiosk(), mission: _mock('fast2'));
      await orderBigMacSet(tester, large: true);
      expect(find.text('미션 성공!'), findsNothing);
      expect(find.textContaining('라지 세트로 키우지 말고'), findsOneWidget);
    });

    testWidgets('연습하기: 가게를 고르고 말로 세트를 담는다', (tester) async {
      await open(tester, const FastfoodKiosk());
      await say(tester, '롯데리아요');
      await say(tester, '포장이요');
      await say(tester, '새우버거 세트 사이다로 주세요');
      expect(find.textContaining('주문하기'), findsOneWidget);
      await say(tester, '주문할게요');
      expect(find.text('새우버거 세트 1개'), findsOneWidget);
      expect(find.text('감자튀김 · 사이다'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('한 일을 서버가 견줄 글로 적는다', () {
      final order = FastfoodOrder(FastfoodBrand.burgerking)
        ..takeOut = true
        ..cart.add(
          FastfoodLine(
            burger: FastfoodBrand.burgerking.burgers.first,
            set: true,
            side: fastfoodSides[1],
            drink: fastfoodDrinks[1],
          ),
        );
      expect(order.answer, 'burgerking|TAKE_OUT|whopper|1|cheesesticks|cider');
      // 이 미션은 쿠폰으로 내야 한다. 다른 수단으로 내면 결제 단계가 틀린 것이다.
      final goal = _mock('fast3').fastfoodGoal!;
      expect(goal.pay, PayMethod.coupon);
      order.pay = PayMethod.card;
      final wrong = gradeFastfoodMission(_mock('fast3'), order, 30)!;
      expect(wrong.reasons.single, '결제는 쿠폰으로 해야 해요. (고른 것: 카드 결제)');
      expect(wrong.wrongSteps, ['결제']);
      order.pay = PayMethod.coupon;
      final grade = gradeFastfoodMission(_mock('fast3'), order, 30)!;
      expect(grade.success, isTrue);
      // 미션이 결제 수단을 정했으면 서버에 보내는 글 끝에 고른 수단이 붙는다.
      expect(
        order.answerFor(goal),
        'burgerking|TAKE_OUT|whopper|1|cheesesticks|cider|coupon',
      );
      // 결제 수단을 정하지 않던 예전 미션(예전 서버)에는 붙이지 않는다.
      expect(
        order.answerFor(const FastfoodGoal(brand: 'burgerking', takeOut: true, burger: 'whopper')),
        'burgerking|TAKE_OUT|whopper|1|cheesesticks|cider',
      );
    });
  });

  group('영화관', () {
    test('오프라인 요금은 조조 경계와 금요일, 공휴일을 구분한다', () {
      final monday = DateTime.utc(2026, 12, 7);
      final friday = DateTime.utc(2026, 12, 11);
      final holiday = DateTime.utc(2027, 5, 5);
      final early = CinemaScreening.practice(monday, '11:00', 120);
      final later = CinemaScreening.practice(monday, '11:01', 120);
      expect((early.adultPrice, early.teenPrice), (10000, 8000));
      expect((later.adultPrice, later.teenPrice), (13000, 10000));
      for (final day in [friday, holiday]) {
        final morning = CinemaScreening.practice(day, '10:30', 90);
        final afternoon = CinemaScreening.practice(day, '13:00', 90);
        expect((morning.adultPrice, morning.teenPrice), (11000, 8000));
        expect((afternoon.adultPrice, afternoon.teenPrice), (14000, 11000));
        expect(afternoon.seniorPrice, 7000);
      }
    });

    testWidgets('영화별 회차와 요금으로 인원부터 입장권까지 같은 금액을 표시한다', (tester) async {
      await open(tester, CinemaKiosk(repository: _ScheduledCinema(), now: _mondayMorning));
      await tap(tester, find.text('명량'));
      expect(find.textContaining('4관 · 2D · 98분'), findsOneWidget);
      expect(find.text('10:20'), findsNothing);
      expect(find.text('예매 마감'), findsNWidgets(2));
      await tap(tester, find.text('09:40'));
      await say(tester, '12시');
      expect(find.text('상영시간표'), findsOneWidget);
      expect(find.textContaining('예매가 마감된 회차'), findsOneWidget);
      await tap(tester, find.text('14:00'));
      expect(find.text('12,000원'), findsOneWidget);
      await tap(tester, find.byTooltip('청소년 늘리기'));
      await tap(tester, find.byTooltip('경로 늘리기'));
      expect(find.text('총 3명 · 28,500원'), findsOneWidget);
      await tap(tester, find.textContaining('자리 고르기'));
      await tap(tester, find.text('알아서 골라 주기'));
      await tap(tester, find.text('3석 · 좌석선택'));
      expect(find.text('28,500원'), findsOneWidget);
      expect(find.textContaining('14:00 ~ 15:38'), findsOneWidget);
      await tap(tester, find.text('결제 수단 선택하기'));
      expect(find.text('28,500원'), findsOneWidget);
      final methodPage = find.ancestor(
        of: find.text('결제 수단 선택'),
        matching: find.byType(ColoredBox),
      ).first;
      expect(tester.widget<ColoredBox>(methodPage).color, Colors.white);
      expect(tester.getCenter(find.text('휴대폰 결제')).dy,
          lessThan(tester.getCenter(find.text('카드 결제')).dy));
      expect(find.text('삼성페이 · 애플페이'), findsOneWidget);
      await tester.ensureVisible(find.text('카드 결제'));
      await tester.tap(find.text('카드 결제'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(find.text('결제 수단 선택'), findsOneWidget);
      expect(find.text('카드 꽂기'), findsNothing);
      await tester.pumpAndSettle();
      await tester.tap(find.text('카드 꽂기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('처리 중'), findsOneWidget);
      expect(find.text('입장권 (연습)'), findsNothing);
      await tester.pumpAndSettle();
      await tap(tester, find.text('카드 뽑기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('입장권 (연습)'), findsOneWidget);
      expect(find.text('28,500원'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('직관적인 영화관에서 모양을 바꿔도 좌석·금액을 유지해 입장권을 발급한다', (tester) async {
      await open(
        tester,
        CinemaKiosk(repository: _ScheduledCinema(), now: _mondayMorning),
        classicUi: true,
      );
      await tap(tester, find.text('명량'));
      await tap(tester, find.text('14:00'));
      await tap(tester, find.textContaining('자리 고르기'));
      await tap(tester, find.text('알아서 골라 주기'));
      await tap(tester, find.text('1석 · 좌석선택'));
      await tap(tester, find.text('결제 수단 선택하기'));
      settings.setClassicUi(false);
      await tester.pumpAndSettle();
      expect(find.text('12,000원'), findsOneWidget);
      settings.setClassicUi(true);
      await tester.pumpAndSettle();
      await say(tester, '삼성페이');
      await tap(tester, find.text('휴대폰 대기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('입장권 (연습)'), findsOneWidget);
      expect(find.text('12,000원'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('오래된 미션 회차를 시간표에 추가하지 않는다', (tester) async {
      await open(
        tester,
        CinemaKiosk(repository: _ScheduledCinema(), now: _mondayMorning),
        mission: const Mission(
          id: 'ai-cinema-expired',
          type: BusinessType.cinema,
          title: '이전 회차',
          goal: '명량 예매',
          level: MissionLevel.easy,
          cinemaGoal: CinemaGoal(
            movie: '명량', time: '15:20', showDate: '2026-12-07', adults: 1,
          ),
        ),
      );
      expect(find.text('미션 선택으로 돌아가기'), findsOneWidget);
      expect(find.text('15:20'), findsNothing);
    });

    testWidgets('마지막 회차가 시작되면 예매를 막고 시간표 갱신을 안내한다', (tester) async {
      var now = DateTime.utc(2026, 12, 7, 4, 59, 55);
      await open(tester, CinemaKiosk(repository: _ScheduledCinema(), now: () => now));
      await tap(tester, find.text('명량'));
      expect(find.textContaining('잔여'), findsOneWidget);
      now = now.add(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('예매 마감'), findsNWidgets(3));
      await tap(tester, find.text('새 시간표 불러오기'));
      expect(find.text('상영작 선택'), findsOneWidget);
    });

    testWidgets('미션 요금과 회차 요금이 다르면 결제를 진행하지 않는다', (tester) async {
      await open(
        tester,
        CinemaKiosk(repository: _ScheduledCinema(), now: _mondayMorning),
        mission: const Mission(
          id: 'ai-cinema-price',
          type: BusinessType.cinema,
          title: '이전 요금',
          goal: '명량 예매',
          level: MissionLevel.easy,
          cinemaGoal: CinemaGoal(
            movie: '명량', time: '14:00', showDate: '2026-12-07',
            hall: 4, totalPrice: 15000, adults: 1,
          ),
        ),
      );
      expect(find.textContaining('요금이 바뀌어'), findsOneWidget);
    });

    testWidgets('포스터가 확인된 상영작만 원래 순위로 표시한다', (tester) async {
      await open(tester, CinemaKiosk(repository: _CinemaRepository()));
      expect(find.text('포스터 없음'), findsNothing);
      expect(find.text('상영작'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    const longTitle = '마지막 기차를 찾아 떠나는 어느 겨울밤의 아주 길고 특별한 이야기';
    const layoutMovies = [Movie(1, longTitle), Movie(2, '별'), Movie(3, '바다')];
    for (final (layout, mission, width, scale, sideBySide) in [
      (CinemaLayout.posterWall, false, 384.0, 1.0, true),
      (CinemaLayout.posterWall, true, 640.0, 1.6, true),
      (CinemaLayout.posterWall, false, 320.0, 1.8, false),
      (CinemaLayout.filmList, false, 384.0, 1.4, false),
      (CinemaLayout.filmList, true, 320.0, 1.8, false),
      (CinemaLayout.hallBoard, false, 320.0, 1.8, false),
      (CinemaLayout.hallBoard, true, 860.0, 1.5, true),
    ]) {
      testWidgets('${mission ? '미션' : '연습'} ${layout.name} 포스터와 긴 제목 정렬 (${width}dp, $scale배)', (tester) async {
        await open(
          tester,
          CinemaKiosk(layout: layout, repository: _PosterMovies(layoutMovies), now: _mondayMorning),
          size: Size(width, 900),
          scale: scale,
          mission: mission ? const Mission(
            id: 'ai-cinema-poster', type: BusinessType.cinema, title: '영화 예매',
            goal: '회차를 골라 주세요', level: MissionLevel.easy,
            cinemaGoal: CinemaGoal(movie: longTitle, time: '12:50', adults: 1),
          ) : null,
        );
        final frames = [for (final movie in layoutMovies) tester.getRect(_posterFrame(movie.rank))];
        final titles = [for (final movie in layoutMovies) tester.getRect(find.text(movie.title))];
        for (var i = 0; i < frames.length; i++) {
          final frame = frames[i];
          expect(frame.width, greaterThan(0));
          expect(frame.width, closeTo(frames.first.width, .01));
          expect(frame.height, closeTo(frames.first.height, .01));
          expect(frame.height, closeTo(frame.width * 1.5, .01));
          if (layout == CinemaLayout.posterWall) {
            expect(titles[i].top, greaterThanOrEqualTo(frame.bottom));
          } else {
            expect(titles[i].left, greaterThan(frame.right));
            expect(titles[i].top, closeTo(frame.top, .01));
          }
          final picture = find.descendant(
            of: _posterFrame(layoutMovies[i].rank), matching: find.byType(Image),
          );
          expect(tester.getRect(picture), frame);
          final image = tester.widget<Image>(picture);
          expect(image.fit, BoxFit.cover);
          expect(image.alignment, Alignment.center);
        }
        final paragraph = tester.renderObject<RenderParagraph>(find.text(longTitle));
        final lines = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: longTitle.length),
        );
        expect(lines.last.top, greaterThan(lines.first.top));
        if (sideBySide) {
          expect(frames[1].left, greaterThanOrEqualTo(frames.first.right));
          expect(frames[1].top, closeTo(frames.first.top, .01));
          expect(frames[1].bottom, closeTo(frames.first.bottom, .01));
          expect(titles[1].top, closeTo(titles.first.top, .01));
        } else {
          expect(frames[1].left, closeTo(frames.first.left, .01));
          expect(frames[1].top, greaterThan(titles.first.bottom));
        }
        await tap(tester, find.text(longTitle));
        final thumbnail = tester.getSize(_posterFrame(1));
        expect(thumbnail.width, 54);
        expect(thumbnail.height, closeTo(thumbnail.width * 1.5, .01));
        expect(find.text('상영시간표'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('포스터 로딩, 성공, 실패 시 목록과 시간표가 밀리지 않는다', (tester) async {
      final movies = [
        for (var rank = 1; rank <= 3; rank++)
          Movie(rank, '영화 $rank', fromPublicData: true,
              posterUrl: 'https://image.tmdb.org/t/p/w500/poster-$rank.jpg'),
      ];
      final frames = [for (final _ in movies) Completer<ImageInfo>()];
      for (var i = 0; i < movies.length; i++) {
        final provider = NetworkImage(movies[i].posterUrl!);
        imageCache.putIfAbsent(provider, () => OneFrameImageStreamCompleter(frames[i].future));
        addTearDown(() => imageCache.evict(provider));
      }
      await open(tester, CinemaKiosk(layout: CinemaLayout.posterWall, repository: _PosterMovies(movies), now: _mondayMorning));
      List<Rect> positions() => [
        for (final movie in movies) ...[
          tester.getRect(_posterFrame(movie.rank)),
          tester.getRect(find.text(movie.title)),
        ],
      ];
      RawImage raw(int rank) => tester.widget<RawImage>(
        find.descendant(of: _posterFrame(rank), matching: find.byType(RawImage)),
      );
      final before = positions();
      expect(raw(1).image, isNull);
      final wide = await tester.runAsync(() => createTestImage(width: 240, height: 90));
      frames[0].complete(ImageInfo(image: wide!));
      frames[1].completeError(StateError('포스터를 읽을 수 없음'));
      await tester.pumpAndSettle();
      expect(raw(1).image!.width, 240);
      expect(raw(1).fit, BoxFit.cover);
      expect(raw(1).alignment, Alignment.center);
      final fallback = find.descendant(of: _posterFrame(2), matching: find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/cinema/projector.jpg',
      ));
      expect(fallback, findsOneWidget);
      expect(positions(), before);
      await tap(tester, find.text(movies.last.title));
      final headerPoster = tester.getRect(_posterFrame(3));
      final headerTitle = tester.getRect(find.text(movies.last.title));
      final firstTime = tester.getRect(find.text(builtinShowTimes.first));
      expect(headerPoster.height, closeTo(headerPoster.width * 1.5, .01));
      expect(raw(3).image, isNull);
      final tall = await tester.runAsync(() => createTestImage(width: 50, height: 150));
      frames[2].complete(ImageInfo(image: tall!));
      await tester.pumpAndSettle();
      expect(raw(3).image!.height, 150);
      expect(tester.getRect(_posterFrame(3)), headerPoster);
      expect(tester.getRect(find.text(movies.last.title)), headerTitle);
      expect(tester.getRect(find.text(builtinShowTimes.first)), firstTime);
      expect(tester.takeException(), isNull);
    });

    testWidgets('내장 미션에는 실제 내장 영화만 표시한다', (tester) async {
      await open(
        tester,
        CinemaKiosk(repository: _CinemaRepository()),
        mission: _mock('cine2'),
      );
      expect(find.text('명량'), findsOneWidget);
      expect(find.text('연습용 상영작'), findsOneWidget);
      expect(find.text('상영작'), findsNothing);
    });

    testWidgets('지난 미션 영화를 임의로 추가하지 않고 돌아가기를 안내한다', (tester) async {
      await open(
        tester,
        CinemaKiosk(repository: _CinemaRepository()),
        mission: const Mission(
          id: 'ai-cinema-old',
          type: BusinessType.cinema,
          title: '지난 미션',
          goal: '이전 상영작 예매',
          level: MissionLevel.easy,
          cinemaGoal: CinemaGoal(movie: '포스터 없음', time: '15:20', adults: 1),
        ),
      );
      expect(find.text('포스터 없음'), findsNothing);
      expect(find.text('미션 선택으로 돌아가기'), findsOneWidget);
    });

    testWidgets('작은 화면의 잔여석과 좌석표가 일치하고 선택한 좌석이 발권된다', (tester) async {
      await open(
        tester,
        const CinemaKiosk(now: _mondayMorning),
        size: const Size(320, 680),
        scale: 1.4,
      );
      await tap(tester, find.text('명량'));
      final availableText = tester
          .widget<Text>(find.textContaining('잔여').first)
          .data!;
      final count = int.parse(
        RegExp(r'\d+').firstMatch(availableText)!.group(0)!,
      );
      await tap(tester, find.text('10:20'));
      await tap(tester, find.text('일반 1명 · 자리 고르기'));
      final seats = find.bySemanticsLabel(RegExp(r'^[A-F][1-8] 자리$'));
      expect(seats, findsNWidgets(count));
      final selected = tester.getSemantics(seats.first).label.split(' ').first;
      await tap(tester, seats.first);
      await tap(tester, find.text('1석 · 좌석선택'));
      expect(find.text(selected), findsOneWidget);
      await tap(tester, find.text('결제 수단 선택하기'));
      await tap(tester, find.text('휴대폰 결제'));
      await tap(tester, find.text('휴대폰 대기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('입장권 (연습)'), findsOneWidget);
      expect(find.text(selected), findsOneWidget);
      expect(find.text('10,000원'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('경로 2명으로 바꾸고 자리를 2개 골라 예매하면 미션 성공', (tester) async {
      await open(tester, const CinemaKiosk(now: _mondayMorning), mission: _mock('cine2'));
      await tap(tester, find.text('명량'));
      await tap(tester, find.text('오후 12시 50분'));
      // 처음에는 일반 1명이다. 일반을 0명으로 줄이고 경로를 2명으로 올린다.
      await tap(tester, find.byTooltip('일반 줄이기'));
      await tap(tester, find.byTooltip('경로 늘리기'));
      await tap(tester, find.byTooltip('경로 늘리기'));
      await tap(tester, find.text('경로 2명 · 자리 고르기'));
      // 자리를 사람 수만큼 고르기 전에는 다음으로 갈 수 없다.
      expect(find.text('자리를 2개 더 골라 주세요'), findsOneWidget);
      await tap(tester, find.text('알아서 골라 주기'));
      await tap(tester, find.text('2석 · 좌석선택'));
      await tap(tester, find.text('결제 수단 선택하기'));
      // 이 미션은 휴대폰 결제가 정답이다.
      await tap(tester, find.text('휴대폰 결제'));
      await tap(tester, find.text('휴대폰 대기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('미션 성공!'), findsOneWidget);
      expect(find.text('입장권 (연습)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('미션과 다른 결제 수단으로 내면 실패하고 이유를 알려 준다', (tester) async {
      await open(tester, const CinemaKiosk(now: _mondayMorning), mission: _mock('cine2'));
      await tap(tester, find.text('명량'));
      await tap(tester, find.text('오후 12시 50분'));
      await tap(tester, find.byTooltip('일반 줄이기'));
      await tap(tester, find.byTooltip('경로 늘리기'));
      await tap(tester, find.byTooltip('경로 늘리기'));
      await tap(tester, find.text('경로 2명 · 자리 고르기'));
      await tap(tester, find.text('알아서 골라 주기'));
      await tap(tester, find.text('2석 · 좌석선택'));
      await tap(tester, find.text('결제 수단 선택하기'));
      // 미션은 휴대폰 결제인데 QR 간편결제로 낸다.
      await tap(tester, find.text('QR 간편결제'));
      await tap(tester, find.text('결제 코드 비추기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('입장권 (연습)'), findsOneWidget);
      expect(
        find.textContaining('결제는 휴대폰으로 해야 해요. (고른 것: QR 간편결제)'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    test('서버에 보내는 영화 예매 내용은 미션이 결제 방법을 정했을 때만 결제 방법을 붙인다', () {
      final booking = CinemaBooking()
        ..movie = builtinMovies.firstWhere((m) => m.title == '명량')
        ..time = '12:50'
        ..adults = 0
        ..seniors = 2
        ..pay = PayMethod.phone;
      const old = CinemaGoal(movie: '명량', time: '12:50', seniors: 2);
      const withPay = CinemaGoal(
        movie: '명량',
        time: '12:50',
        seniors: 2,
        pay: PayMethod.phone,
      );
      expect(booking.answerFor(old), '명량|12:50|0|0|2');
      expect(booking.answerFor(withPay), '명량|12:50|0|0|2|phone');
      // QR 간편결제나 영화관람권처럼 미션이 정하지 않는 수단으로 내면 "-"로 적는다.
      booking.pay = null;
      expect(booking.answerFor(withPay), '명량|12:50|0|0|2|-');
    });

    testWidgets('결제 도중 뒤로 가면 좌석이 유지되고 관람권 번호를 고쳐서 발권할 수 있다', (tester) async {
      await open(
        tester,
        CinemaKiosk(repository: _ScheduledCinema(), now: _mondayMorning),
      );
      await tap(tester, find.text('명량'));
      await tap(tester, find.text('14:00'));
      await tap(tester, find.text('일반 1명 · 자리 고르기'));
      final seat = find.bySemanticsLabel(RegExp(r'^[A-F][1-8] 자리$')).first;
      final selected = tester.getSemantics(seat).label.split(' ').first;
      await tap(tester, seat);
      await tap(tester, find.text('1석 · 좌석선택'));
      await tap(tester, find.text('좌석 다시 고르기'));
      expect(find.text(selected), findsOneWidget);
      await tap(tester, find.text('1석 · 좌석선택'));
      await tap(tester, find.text('결제 수단 선택하기'));
      await tap(tester, find.text('휴대폰 결제'));
      await tester.tap(find.text('휴대폰 대기'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('결제 수단 선택'), findsOneWidget);
      expect(find.text('입장권 (연습)'), findsNothing);

      await tap(tester, find.text('영화관람권'));
      for (final digit in ['0', '0', '0', '0']) {
        await tap(tester, find.text(digit).last);
      }
      await tap(tester, find.text('관람권 사용하기'));
      expect(find.textContaining('번호가 달라요.'), findsOneWidget);
      for (final digit in ['4', '8', '2', '6']) {
        await tap(tester, find.text(digit).last);
      }
      await tap(tester, find.text('관람권 사용하기'));
      expect(find.text('영화관람권 사용 완료'), findsOneWidget);
      expect(find.text(selected), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('승인 애니메이션 중 상영이 시작되면 입장권을 발급하지 않는다', (tester) async {
      var now = _mondayMorning();
      await open(
        tester,
        CinemaKiosk(repository: _ScheduledCinema(), now: () => now),
      );
      await tap(tester, find.text('명량'));
      await tap(tester, find.text('14:00'));
      await tap(tester, find.text('일반 1명 · 자리 고르기'));
      await tap(tester, find.text('알아서 골라 주기'));
      await tap(tester, find.text('1석 · 좌석선택'));
      await tap(tester, find.text('결제 수단 선택하기'));
      await tap(tester, find.text('QR 간편결제'));
      await tester.tap(find.text('결제 코드 비추기'));
      await tester.pump();
      now = DateTime.utc(2026, 12, 7, 5);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('상영시간표'), findsOneWidget);
      expect(find.text('입장권 (연습)'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('말로 영화·시각·인원·자리를 고른다', (tester) async {
      await open(tester, const CinemaKiosk(now: _mondayMorning));
      await say(tester, '국제시장 볼게요');
      await say(tester, '3시 20분이요');
      await say(tester, '일반 한 명 청소년 한 명');
      expect(find.text('일반 1명 · 청소년 1명 · 자리 고르기'), findsOneWidget);
      await say(tester, '다음');
      await say(tester, '알아서 골라 줘');
      await say(tester, '결제할게요');
      expect(find.text('예매 내역 확인'), findsOneWidget);
      await say(tester, '결제 수단 선택');
      expect(find.text('카드 결제'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('공항', () {
    // 예약 확인증 번호는 원래 매번 바뀐다. 아래 시험들은 번호를 하나로 고정해 둔다.
    setUp(
      () => AirportBooking.pinned = const AirportBooking(
        'K7Q2MX',
        '1802345678901',
      ),
    );
    tearDown(() => AirportBooking.pinned = null);

    testWidgets('항공사 → 여권 → 항공편 → 위험물 동의 → 배정된 자리 확인 → 짐 없이 체크인하면 미션 성공', (
      tester,
    ) async {
      await open(tester, const AirportKiosk(), mission: _mock('air1'));
      // 첫 화면: 항공사를 고른다(인천공항 공용 키오스크처럼).
      await tap(tester, find.text('진에어'));
      await tap(tester, find.text('여권 올려놓기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('여권을 읽었어요'), findsOneWidget);
      await tap(tester, find.text('정보가 맞아요'));
      await say(tester, 'LJ263 이요');
      // 위험물 안내에 동의해야 자리로 간다.
      expect(find.text('부치는 짐에 넣을 수 없는 물건'), findsOneWidget);
      await tap(tester, find.text('확인했어요 (동의)'));
      // 자리는 체크인할 때 정해진다. 창가로 바꿔 달라고 해도 바뀌지 않는다.
      final confirm = find.textContaining('· 확인');
      final before = tester.widget<Text>(confirm).data;
      await say(tester, '창가 자리로 바꿔 주세요');
      expect(
        find.textContaining('자리는 체크인할 때 자동으로 정해져서 바꿀 수 없어요. 내 자리는'),
        findsOneWidget,
      );
      expect(tester.widget<Text>(confirm).data, before);
      await tap(tester, confirm);
      await tap(tester, find.text('부칠 짐 없음 · 다음'));
      await tap(tester, find.text('탑승권 출력'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('미션 성공!'), findsOneWidget);
      expect(find.text('탑승권 (연습)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('배정된 자리 말고 다른 자리를 눌러도 바뀌지 않고 바꿀 수 없다고 알려 준다', (
      tester,
    ) async {
      await open(tester, const AirportKiosk(), mission: _mock('air1'));
      await tap(tester, find.text('진에어'));
      await tap(tester, find.text('여권 올려놓기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tap(tester, find.text('정보가 맞아요'));
      await say(tester, 'LJ263 이요');
      await tap(tester, find.text('확인했어요 (동의)'));
      expect(find.textContaining('바꿀 수 없어요'), findsOneWidget); // 자리 화면 안내
      final mine = tester.widget<Text>(find.textContaining('· 확인')).data!;
      final myName = mine.split(' ').first;
      // 내 자리가 아닌 빈자리를 하나 누른다.
      final emptyLabel = RegExp(r'^2[1-8][A-F] (창가|통로|가운데) 자리$');
      final empty = find.byWidgetPredicate(
        (w) => w is Semantics && emptyLabel.hasMatch(w.properties.label ?? ''),
      );
      expect(empty, findsWidgets);
      await tester.ensureVisible(empty.first);
      await tester.pumpAndSettle();
      await tap(tester, empty.first);
      // 배치도를 내려 봐도 늘 보이는 맨 위 안내가 바꿀 수 없다고 알려 준다.
      expect(find.text('자리는 바꿀 수 없어요. 내 자리 $myName를 확인하고 아래 확인을 눌러 주세요.'), findsOneWidget);
      expect(tester.widget<Text>(find.textContaining('· 확인')).data, mine);
      expect(tester.takeException(), isNull);
    });

    testWidgets('예약번호를 틀리면 못 찾고, 맞게 누르면 항공편 고르기로 간다', (tester) async {
      await open(tester, const AirportKiosk(), mission: _mock('air2'));
      await tap(tester, find.text('대한항공'));
      await tap(tester, find.text('예약번호로 찾기'));
      // 연습용 예약 확인증에 번호가 적혀 있다.
      expect(find.textContaining('K7Q2MX'), findsOneWidget);
      Future<void> typeIn(String s) async {
        for (final ch in s.split('')) {
          await tap(tester, find.byKey(ValueKey('key-$ch')));
        }
      }

      // 6자리를 다 누르기 전에는 찾기를 누를 수 없다.
      await typeIn('K7Q2M');
      await tap(tester, find.text('예약 찾기'));
      expect(find.text('예약을 찾을 수 없어요. 번호를 다시 확인해 주세요.'), findsNothing);
      await typeIn('A');
      await tap(tester, find.text('예약 찾기'));
      expect(find.text('예약을 찾을 수 없어요. 번호를 다시 확인해 주세요.'), findsOneWidget);
      // 지우기 키도 된다.
      await typeIn('K7Q2MA');
      await tap(tester, find.byKey(const ValueKey('key-<')));
      await typeIn('X');
      await tap(tester, find.text('예약 찾기'));
      expect(find.text('KE651'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('전자항공권 번호는 말로 해도 찾고, 여권으로 돌아갈 수도 있다', (tester) async {
      await open(tester, const AirportKiosk(), mission: _mock('air2'));
      await tap(tester, find.text('대한항공'));
      await say(tester, '전자항공권 번호로 할게요');
      expect(find.textContaining('180-2345678901'), findsOneWidget);
      await tap(tester, find.text('여권으로 할게요'));
      expect(find.text('여권 올려놓기'), findsOneWidget);
      await tap(tester, find.text('전자항공권 번호'));
      await say(tester, '180 2345678901');
      expect(find.text('KE651'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('English를 누르면 키오스크 화면 글자가 영어로 바뀐다', (tester) async {
      await open(tester, const AirportKiosk(), mission: _mock('air2'));
      await tap(tester, find.text('English'));
      expect(find.text('Select your airline'), findsOneWidget);
      expect(find.text('Korean Air'), findsOneWidget);
      // 맨 위 단계 줄의 이름도 영어로 보인다.
      expect(find.text('Airline'), findsOneWidget);
      expect(find.text('항공사'), findsNothing);
      await tap(tester, find.text('Korean Air'));
      expect(find.text('Scan passport'), findsOneWidget);
      expect(find.text('ID check'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('영어로 바꾸면 영어로 말해서 끝까지 체크인하고, 나가면 한국어로 돌아온다', (tester) async {
      const passportKe651 = Mission(
        id: 'air-test-en',
        type: BusinessType.airport,
        level: MissionLevel.normal,
        title: '방콕행 체크인',
        goal: '방콕 가는 대한항공 KE651편을 체크인하세요. 본인 확인은 여권으로 하세요. 부칠 짐은 1개예요.',
        airportGoal: AirportGoal(
          flightId: 'KE651',
          destination: '방콕',
          bags: 1,
          idMethod: 'passport',
        ),
      );
      await open(tester, const AirportKiosk(), mission: passportKe651);
      await say(tester, 'English please');
      expect(voice.language, 'en');
      expect(find.text('Select your airline'), findsOneWidget);
      await say(tester, 'Korean Air');
      await say(tester, 'scan my passport');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await say(tester, 'Yes, that is correct');
      await say(tester, 'flight 651');
      expect(find.text('Not allowed in checked baggage'), findsOneWidget);
      await say(tester, 'I agree');
      // Seats are fixed at check-in: asking for a window seat only explains that.
      await say(tester, 'window seat');
      expect(
        find.textContaining('Seats are assigned at check-in and cannot be changed. Your seat is'),
        findsOneWidget,
      );
      expect(find.textContaining('· Confirm'), findsOneWidget);
      await say(tester, 'OK next');
      await say(tester, 'one bag');
      expect(find.text('1 bag(s) · Next'), findsOneWidget);
      await say(tester, 'next');
      await say(tester, 'print');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('미션 성공!'), findsOneWidget);
      await say(tester, 'done');
      expect(voice.language, 'ko');
      expect(tester.takeException(), isNull);
    });

    testWidgets('일본어로 말해도 알아듣는다', (tester) async {
      await open(tester, const AirportKiosk(), mission: _mock('air2'));
      await tap(tester, find.text('日本語'));
      expect(voice.language, 'ja');
      await say(tester, '大韓航空でお願いします');
      expect(find.text('旅券をスキャン'), findsOneWidget);
      await say(tester, 'パスポートを置きました');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await say(tester, 'はい');
      expect(find.textContaining('HONG GILDONG 様のご予約'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('서버 미션의 편이 오늘 목록에서 빠져도 그 편 그대로 체크인할 수 있다', (tester) async {
      const mission = Mission(
        id: 'ai-airport-1',
        type: BusinessType.airport,
        level: MissionLevel.easy,
        title: '삿포로행 체크인',
        goal: '삿포로 가는 OZ174편을 체크인하세요. 부칠 짐은 없어요.',
        airportGoal: AirportGoal(
          flightId: 'OZ174',
          destination: '삿포로',
          flight: Flight(
            'OZ174',
            '아시아나항공',
            '삿포로',
            '19:40',
            gate: '27',
            terminal: 'T1',
            fromPublicData: true,
          ),
        ),
      );
      await open(tester, const AirportKiosk(), mission: mission);
      await tap(tester, find.text('아시아나항공'));
      await tap(tester, find.text('여권 올려놓기'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tap(tester, find.text('정보가 맞아요'));
      expect(find.text('19:40'), findsOneWidget);
      await tap(tester, find.text('OZ174'));
      await tap(tester, find.text('확인했어요 (동의)'));
      await tap(tester, find.textContaining('· 확인'));
      await tap(tester, find.text('부칠 짐 없음 · 다음'));
      await tap(tester, find.text('탑승권 출력'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('미션 성공!'), findsOneWidget);
      expect(find.text('27', skipOffstage: false), findsOneWidget); // 탑승구
      expect(tester.takeException(), isNull);
    });

    test('자리 글자로 창가·통로를 가리고, 한 일을 서버가 견줄 글로 적는다', () {
      expect(seatKind('23A'), 'window');
      expect(seatKind('23F'), 'window');
      expect(seatKind('23C'), 'aisle');
      expect(seatKind('23B'), 'middle');
      final c = CheckIn()
        ..flight = builtinFlights.firstWhere((f) => f.flightId == 'KE651')
        ..seat = '21C'
        ..bags = 1
        ..idMethod = 'booking';
      // 미션이 자리를 정하지 않으므로 자리는 "-"로 적는다.
      expect(
        c.answerFor(
          const AirportGoal(flightId: 'KE651', destination: '방콕', bags: 1),
        ),
        'KE651|-|1',
      );
      expect(c.answerFor(_mock('air2').airportGoal!), 'KE651|-|1|booking');
      // 자리는 체크인할 때 정해져 바꿀 수 없으므로 어느 자리든 채점하지 않는다.
      final grade = gradeAirportMission(_mock('air2'), c, 30)!;
      expect(grade.success, isTrue);
      expect(grade.wrongSteps, isEmpty);
    });

    test('기본 공항 미션은 본인 확인 방법마다 하나씩이고 자리를 정하지 않는다', () {
      final missions = MockMissions.of(BusinessType.airport);
      expect(missions.map((m) => m.airportGoal!.idMethod), [
        'passport',
        'booking',
        'eticket',
      ]);
      expect(missions.map((m) => m.airportGoal!.bags), [0, 1, 2]);
      for (final m in missions) {
        expect(m.airportGoal!.seat, isNull);
      }
    });

    test('예약 확인증 번호는 매번 새로 만들고, 항공사 번호로 시작한다', () {
      AirportBooking.pinned = null;
      final made = [for (var i = 0; i < 20; i++) AirportBooking.random('KE')];
      for (final b in made) {
        expect(b.bookingRef, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
        expect(b.eticketNo, matches(RegExp(r'^180\d{10}$')));
      }
      expect(made.map((b) => b.bookingRef).toSet().length, greaterThan(1));
      expect(made.map((b) => b.eticketNo).toSet().length, greaterThan(1));
    });

    const byBooking = Mission(
      id: 'ai-airport-2',
      type: BusinessType.airport,
      level: MissionLevel.easy,
      title: '방콕행 체크인',
      goal: '방콕 가는 KE651편을 체크인하세요. 본인 확인은 예약번호로 하세요.',
      airportGoal: AirportGoal(
        flightId: 'KE651',
        destination: '방콕',
        idMethod: 'booking',
        booking: AirportBooking('QW3RTY', '1809876543210'),
      ),
    );

    test('미션이 본인 확인 방법을 정하면 그 방법으로 해야 하고, 한 일에도 적는다', () {
      final c = CheckIn()
        ..flight = builtinFlights.firstWhere((f) => f.flightId == 'KE651')
        ..idMethod = 'passport';
      final grade = gradeAirportMission(byBooking, c, 30)!;
      expect(grade.success, isFalse);
      expect(grade.wrongSteps, ['본인 확인']);
      expect(c.answerFor(byBooking.airportGoal!), 'KE651|-|0|passport');
      c.idMethod = 'booking';
      expect(gradeAirportMission(byBooking, c, 30)!.success, isTrue);
      expect(c.answerFor(byBooking.airportGoal!), 'KE651|-|0|booking');
    });

    testWidgets('서버 미션의 예약번호가 확인증에 나오고, 그 번호로 찾으면 미션 성공', (tester) async {
      AirportBooking.pinned = null;
      await open(tester, const AirportKiosk(), mission: byBooking);
      await tap(tester, find.text('대한항공'));
      await tap(tester, find.text('예약번호로 찾기'));
      expect(find.textContaining('QW3RTY'), findsOneWidget);
      expect(find.textContaining('180-9876543210'), findsOneWidget);
      for (final ch in 'QW3RTY'.split('')) {
        await tap(tester, find.byKey(ValueKey('key-$ch')));
      }
      await tap(tester, find.text('예약 찾기'));
      await tap(tester, find.text('KE651'));
      await tap(tester, find.text('확인했어요 (동의)'));
      await tap(tester, find.textContaining('· 확인'));
      await tap(tester, find.text('부칠 짐 없음 · 다음'));
      await tap(tester, find.text('탑승권 출력'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('미션 성공!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('서버가 보낸 본인 확인 방법과 예약 확인증 번호를 읽는다', () {
      final m = generatedExtraMissionFromJson(BusinessType.airport, {
        'id': 'ai-airport-179600000099',
        'title': '방콕행 체크인',
        'situation': '비행기를 타러 공항에 왔어요.',
        'goal': '방콕 가는 KE651편을 체크인하세요.',
        'level': 'easy',
        'hints': <String>[],
        'extra': {
          'spec': {
            'flightId': 'KE651',
            'destination': '방콕',
            'seat': null,
            'bags': 0,
            'idMethod': 'eticket',
            'bookingRef': 'AB2CD3',
            'eticketNo': '1801234567890',
          },
          'texts': <String>[],
        },
      });
      expect(m.airportGoal!.idMethod, 'eticket');
      expect(m.airportGoal!.booking!.bookingRef, 'AB2CD3');
      expect(m.airportGoal!.booking!.eticketNo, '1801234567890');
    });
  });

  test('서버가 만든 영화관 미션을 앱의 미션으로 바꾼다', () {
    final m = generatedExtraMissionFromJson(BusinessType.cinema, {
      'id': 'ai-cinema-179600000012',
      'title': "'명량' 예매",
      'situation': '부부가 같이 영화를 보러 왔어요.',
      'goal': "'명량' 오후 3시 20분 상영을 경로 2명으로 예매하세요.",
      'level': 'normal',
      'timeLimitSec': 240,
      'hints': ['영화를 고른 뒤 상영 시각을 누르세요.'],
      'credit': 100,
      'extra': {
        'spec': {
          'movie': '명량',
          'time': '15:20',
          'adults': 0,
          'teens': 0,
          'seniors': 2,
        },
        'texts': ["'명량' 보기", '오후 3시 20분 상영', '경로 2명', '자리 2개 고르기'],
      },
    });
    expect(m.cinemaGoal!.seniors, 2);
    expect(m.credit, 100);
    expect(m.gradable, isTrue);
    final b = CinemaBooking()
      ..movie = const Movie(1, '명량')
      ..time = '15:20'
      ..adults = 0
      ..seniors = 2;
    expect(b.answer, '명량|15:20|0|0|2');
    expect(m.cinemaGoal!.seats, hasLength(2));
    expect(gradeCinemaMission(m, b, 60)!.wrongSteps, ['좌석']);
    b.seats.addAll(m.cinemaGoal!.seats.reversed);
    expect(b.answerFor(m.cinemaGoal), b.answer);
    expect(gradeCinemaMission(m, b, 60)!.success, isTrue);
  });

  test('서버 지정 좌석은 선택한 순서와 무관하게 채점하고 실제 예매 좌석을 보낸다', () {
    final mission = generatedExtraMissionFromJson(BusinessType.cinema, {
      'id': 'ai-cinema-seat-test',
      'title': '세 명 예매',
      'goal': '세 명이 함께 관람해요.',
      'extra': {
        'spec': {
          'movie': '유 캔 씨 에브리씽', 'time': '18:00', 'adults': 3,
          'seats': ['F2', 'F3', 'F4'],
        },
      },
    });
    final booking = CinemaBooking()
      ..movie = const Movie(1, '유 캔 씨 에브리씽')
      ..time = '18:00'
      ..adults = 3
      ..seats.addAll(['F4', 'F2', 'F3']);
    expect(gradeCinemaMission(mission, booking, 42)!.success, isTrue);
    expect(booking.answerFor(mission.cinemaGoal), '유 캔 씨 에브리씽|18:00|3|0|0|F2,F3,F4');
    booking.seats[1] = 'C2';
    expect(gradeCinemaMission(mission, booking, 42)!.wrongSteps, ['좌석']);
    expect(booking.answerFor(mission.cinemaGoal), '유 캔 씨 에브리씽|18:00|3|0|0|C2,F3,F4');
  });

  testWidgets('설정: 조절 막대를 밀어 음성 안내의 소리 크기와 빠르기를 바꾼다', (tester) async {
    await open(tester, const SettingsScreen());
    expect(settings.voiceVolume, 1.0);
    final sliders = find.byType(Slider);
    expect(sliders, findsNWidgets(2));
    await tester.ensureVisible(sliders.first);
    await tester.pumpAndSettle();
    // 소리 크기 막대를 왼쪽으로 민다.
    await tester.drag(sliders.first, const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(settings.voiceVolume, lessThan(1.0));
    // 말 빠르기 막대를 오른쪽으로 민다.
    final before = settings.voiceRate;
    await tester.ensureVisible(sliders.last);
    await tester.pumpAndSettle();
    await tester.drag(sliders.last, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(settings.voiceRate, greaterThan(before));
    expect(tester.takeException(), isNull);
  });
}
