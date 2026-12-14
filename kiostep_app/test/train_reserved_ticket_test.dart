import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/data/train_kiosk_layout.dart';
import 'package:kiostep_app/data/train_ticket_store.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/train/train_kiosk.dart' show dateText;
import 'package:material_ui/material_ui.dart' show Draggable, ElevatedButton;
import 'package:shared_preferences/shared_preferences.dart';

/// 마이크로 들은 말을 정해 둔다.
class _Microphone extends FakeVoiceService {
  String transcript = '';

  @override
  Future<String?> listen({void Function(String)? onPartial}) async => transcript;
}

/// 서울에서 떠나는 경로 1명 표.
TrainBookingDraft _ticket({
  required String to,
  required DateTime date,
  String time = '10:28',
  String number = '101',
  PayMethod pay = PayMethod.card,
}) => TrainBookingDraft()
  ..departure = const Station(id: 'seoul', name: '서울')
  ..arrival = Station(id: to, name: to)
  ..date = date
  ..adults = 0
  ..seniors = 1
  ..payMethod = pay
  ..train = Train(
    id: 't$number',
    type: 'KTX',
    number: number,
    departTime: time,
    arriveTime: '13:05',
    adultPrice: 59800,
    seatsLeft: 4,
  );

/// 예약한 승차권 찾기: 승차권 사기로 산 표를 날짜별로 보여 주고, 골라서 결제 없이 뽑는다.
void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final dayAfter = DateTime(now.year, now.month, now.day + 2);

  /// 산 표를 모아 둔다. [mission]이면 미션하기에서 산 표.
  Future<void> keep(TrainBookingDraft t, {bool mission = false}) =>
      TrainTicketStore.add(t, mission: mission);

  /// 모아 둔 표. [mission]이면 미션하기에서 산 표.
  Future<List<TrainBookingDraft>> kept({bool mission = false, DateTime? now}) =>
      TrainTicketStore.upcoming(mission: mission, now: now);

  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> openTrain(
    WidgetTester tester, {
    bool mission = false,
    Size size = const Size(1080, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(endMission);
    await tester.pumpWidget(KioStepApp(settings: AppSettings()));
    await tap(tester, '시작하기');
    await tap(tester, '로그인 없이 둘러보기');
    await tap(tester, '기차');
    if (mission) {
      await tap(tester, '미션하기');
      await tap(tester, '서울에서 대전까지');
      await tap(tester, '시작하기');
    } else {
      await tap(tester, '연습하기');
    }
  }

  /// 승차권 사기: 대전, 내일, 빠른 열차, [adults]명, KTX 101 일반실, 카드 결제.
  Future<void> buyToDaejeon(WidgetTester tester, {int adults = 1}) async {
    await tap(tester, '승차권 사기');
    await tap(tester, '대전');
    await tap(tester, '대전역으로 · 확인');
    await tap(tester, '내일');
    await tap(tester, '${dateText(tomorrow)} · 확인');
    await tap(tester, '빠른 열차');
    await tap(tester, '빠른 열차 · 확인');
    if (adults != 1) {
      // 어른·청소년 줄(둘째 줄)의 숫자 단추.
      final f = find.text('$adults').at(1);
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }
    await tap(tester, '모두 $adults명 · 확인');
    await tap(tester, '일반실');
    await tap(tester, 'KTX 101 · 일반실 · 확인');
    await tap(tester, '카드 결제');
    final card = tester.getCenter(find.byType(Draggable<String>));
    final slot = tester.getCenter(find.text('카드 넣는 곳'));
    await tester.timedDragFrom(
      card,
      slot - card,
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();
    await tap(tester, '카드 뺐어요 · 승차권 받기');
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TrainTicketStore.reset();
    voice = FakeVoiceService();
    TrainKioskLayout.pinned = TrainKioskLayout.standard;
    TrainPracticeStation.pinned = '서울';
  });

  tearDown(() {
    TrainKioskLayout.pinned = null;
    TrainPracticeStation.pinned = null;
    AuthRepository.current = null;
  });

  testWidgets('산 표가 없으면 없다고 알려 주고 승차권 사기로 돌려보낸다', (tester) async {
    await openTrain(tester);

    await tap(tester, '예약한 승차권 찾기');
    expect(find.text('예약한 승차권이 없어요'), findsOneWidget);
    await tap(tester, '승차권 사러 가기');

    expect(find.text('승차권 사기'), findsOneWidget);
    expect(find.text('예약한 승차권이 없어요'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('연습하기에서 산 표가 날짜 아래에 나오고, 골라서 결제 없이 뽑는다', (tester) async {
    await openTrain(tester);
    await buyToDaejeon(tester);
    expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    await tap(tester, '처음으로');
    await tap(tester, '연습하기');

    await tap(tester, '예약한 승차권 찾기');
    expect(find.text('예약한 승차권 1장'), findsOneWidget);
    expect(find.text(dateText(tomorrow)), findsOneWidget);
    expect(find.text('내일'), findsOneWidget);
    expect(find.text('06:00 출발 · KTX 101'), findsOneWidget);
    expect(find.text('일반실 · 어른 1명'), findsOneWidget);
    await tap(tester, '서울 → 대전');

    // 예약 내역: 살 때 결제한 표라서 결제 화면 없이 바로 뽑는다.
    expect(find.text('예약 내역'), findsOneWidget);
    expect(find.textContaining('결제 완료'), findsOneWidget);
    expect(find.text('카드 결제'), findsNothing);
    await tap(tester, '승차권 뽑기');

    expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    expect(find.text('예약한 승차권을 찾았어요'), findsOneWidget);
    expect(find.text('살 때 결제했어요'), findsOneWidget);
    // 지금 카드를 넣지 않았으니 카드를 챙기라고 하지 않는다.
    expect(find.text('승차권을 꼭 챙기세요.'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, '처음으로'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('작은 휴대폰: 여러 날의 표가 날짜별로 모여 나온다', (tester) async {
    await keep(_ticket(to: '부산', date: dayAfter, time: '09:00'));
    await keep(_ticket(to: '대전', date: tomorrow, time: '14:30'));
    await keep(_ticket(to: '강릉', date: tomorrow, time: '08:10'));
    await openTrain(tester, size: const Size(768, 1664));

    await tap(tester, '예약한 승차권 찾기');
    expect(find.text('예약한 승차권 3장'), findsOneWidget);
    // 날짜 순서, 같은 날은 출발 시각 순서.
    final tops = [
      for (final text in [
        dateText(tomorrow),
        '서울 → 강릉',
        '서울 → 대전',
        dateText(dayAfter),
        '서울 → 부산',
      ])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(tester.takeException(), isNull);
  });

  testWidgets('말로 표를 고르고 승차권을 뽑는다', (tester) async {
    final microphone = _Microphone();
    voice = microphone;
    await keep(_ticket(to: '부산', date: tomorrow));
    await keep(_ticket(to: '대전', date: dayAfter, pay: PayMethod.phone));
    await openTrain(tester);

    Future<void> say(String words) async {
      microphone.transcript = words;
      await tester.tap(find.byTooltip('말로 하기'));
      await tester.pumpAndSettle();
    }

    await say('예약한 승차권 찾을게요');
    expect(find.text('예약한 승차권 2장'), findsOneWidget);
    await say('대전 가는 표요');
    expect(find.text('예약 내역'), findsOneWidget);
    expect(find.text('대전'), findsOneWidget);
    await say('승차권 뽑아 주세요');
    expect(find.text('승차권이 나왔어요!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"두 번째"라고 말하면 둘째 표를 고른다', (tester) async {
    final microphone = _Microphone();
    voice = microphone;
    await keep(_ticket(to: '부산', date: tomorrow));
    await keep(_ticket(to: '대전', date: dayAfter));
    await openTrain(tester);
    await tap(tester, '예약한 승차권 찾기');

    microphone.transcript = '두 번째 표';
    await tester.tap(find.byTooltip('말로 하기'));
    await tester.pumpAndSettle();

    expect(find.text('예약 내역'), findsOneWidget);
    expect(find.text('대전'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('미션하기에서는 승차권을 뽑은 뒤 첫 화면으로 돌아가 미션을 이어 한다', (tester) async {
    await keep(_ticket(to: '부산', date: tomorrow), mission: true);
    await openTrain(tester, mission: true);

    await tap(tester, '예약한 승차권 찾기');
    await tap(tester, '서울 → 부산');
    await tap(tester, '승차권 뽑기');

    // 미션 성공·실패로 치지 않고, 미션은 승차권 사기로 한다고 알려 준다.
    expect(find.text('미션 성공!'), findsNothing);
    expect(find.textContaining('지금 미션은 "승차권 사기"로 해요.'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, '처음으로'), findsNothing);
    await tap(tester, '첫 화면으로 · 미션 계속하기');

    expect(find.text('승차권 사기'), findsOneWidget);
    expect(find.text('예약한 승차권 찾기'), findsOneWidget);
    expect(currentMission.value, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('연습하기에서는 연습에서 산 표만 보인다', (tester) async {
    await keep(_ticket(to: '부산', date: tomorrow));
    await keep(_ticket(to: '강릉', date: tomorrow), mission: true);
    await openTrain(tester);

    await tap(tester, '예약한 승차권 찾기');
    expect(find.text('예약한 승차권 1장'), findsOneWidget);
    expect(find.text('서울 → 부산'), findsOneWidget);
    expect(find.text('서울 → 강릉'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('미션하기에서는 미션에서 산 표만 보인다', (tester) async {
    await keep(_ticket(to: '부산', date: tomorrow));
    await keep(_ticket(to: '강릉', date: tomorrow), mission: true);
    await openTrain(tester, mission: true);

    await tap(tester, '예약한 승차권 찾기');
    expect(find.text('예약한 승차권 1장'), findsOneWidget);
    expect(find.text('서울 → 강릉'), findsOneWidget);
    expect(find.text('서울 → 부산'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('미션하기에서 미션으로 산 표가 없으면, 연습에서 산 표가 있어도 없다고 알려 준다', (tester) async {
    await keep(_ticket(to: '부산', date: tomorrow));
    await openTrain(tester, mission: true);

    await tap(tester, '예약한 승차권 찾기');
    expect(find.text('예약한 승차권이 없어요'), findsOneWidget);
    expect(find.textContaining('미션대로 표를 사면'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('미션하기에서는 미션대로 산 표만 모은다', (tester) async {
    await openTrain(tester, mission: true);
    // 미션은 어른 1명인데 2명으로 산다.
    await buyToDaejeon(tester, adults: 2);
    expect(find.text('미션 성공!'), findsNothing);
    expect(await kept(mission: true), isEmpty);
    expect(await kept(), isEmpty);
  });

  testWidgets('미션대로 산 표는 예약한 승차권에 모인다', (tester) async {
    await openTrain(tester, mission: true);
    await buyToDaejeon(tester);
    expect(find.text('미션 성공!'), findsOneWidget);

    final list = await kept(mission: true);
    // 연습에서 산 표 쪽에는 들어가지 않는다.
    expect(await kept(), isEmpty);
    expect(list, hasLength(1));
    expect(list.single.arrival!.name, '대전');
    expect(list.single.date, tomorrow);
    expect(list.single.payMethod, PayMethod.card);
  });

  group('산 표 모아 두기', () {
    final noon = DateTime(today.year, today.month, today.day, 12);

    test('떠난 열차의 표는 빼고, 날짜와 출발 시각 순서로 돌려준다', () async {
      await keep(_ticket(to: '부산', date: dayAfter, time: '07:00'));
      await keep(_ticket(to: '광주송정', date: today, time: '15:20'));
      await keep(_ticket(to: '대전', date: today, time: '09:00'));
      await keep(
        _ticket(to: '강릉', date: today.subtract(const Duration(days: 1))),
      );
      await keep(_ticket(to: '동대구', date: tomorrow, time: '18:00'));
      await keep(_ticket(to: '수원', date: tomorrow, time: '06:30'));

      final list = await kept(now: noon);
      expect(
        [for (final t in list) t.arrival!.name],
        ['광주송정', '수원', '동대구', '부산'],
      );
    });

    test('앱을 다시 켜도 남아 있고, 산 내용이 그대로다', () async {
      final bought = _ticket(to: '부산', date: tomorrow, pay: PayMethod.coupon)
        ..adults = 2
        ..children = 1
        ..seatClass = SeatClass.special;
      await keep(bought);
      // 앱을 껐다 켠 것처럼 기억을 지우고 기기에서 다시 읽는다.
      TrainTicketStore.reset();

      final t = (await kept(now: noon)).single;
      expect(t.departure!.name, '서울');
      expect(t.arrival!.name, '부산');
      expect(t.date, tomorrow);
      expect(t.train!.label, 'KTX 101');
      expect(t.train!.departTime, '10:28');
      expect(t.kind, TrainKind.fast);
      expect(t.peopleText, '경로 1명 · 어른 2명 · 어린이 1명');
      expect(t.seatClass, SeatClass.special);
      expect(t.payMethod, PayMethod.coupon);
      expect(t.totalPrice, bought.totalPrice);
    });

    test('연습에서 산 표와 미션에서 산 표를 따로 돌려준다', () async {
      await keep(_ticket(to: '부산', date: tomorrow));
      await keep(_ticket(to: '대전', date: tomorrow), mission: true);
      await keep(_ticket(to: '강릉', date: dayAfter), mission: true);
      // 앱을 껐다 켜도 구분이 남는다.
      TrainTicketStore.reset();

      expect(
        [for (final t in await kept(now: noon)) t.arrival!.name],
        ['부산'],
      );
      expect(
        [for (final t in await kept(mission: true, now: noon)) t.arrival!.name],
        ['대전', '강릉'],
      );
    });

    test('회원마다 따로 모은다', () async {
      await keep(_ticket(to: '부산', date: tomorrow));
      AuthRepository.current = const Member(memberId: 7, loginId: 'kim', name: '김연습');
      expect(await kept(now: noon), isEmpty);
      await keep(_ticket(to: '대전', date: tomorrow));
      expect(
        (await kept(now: noon)).single.arrival!.name,
        '대전',
      );

      AuthRepository.current = null;
      expect(
        (await kept(now: noon)).single.arrival!.name,
        '부산',
      );
    });
  });
}
