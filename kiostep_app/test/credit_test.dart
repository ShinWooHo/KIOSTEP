import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/screens/common/face_check_dialog.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/format.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/cafe_kiosk_layout.dart';
import 'package:kiostep_app/data/cafe_models.dart';
import 'package:kiostep_app/data/credit_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/mock/mock_cafe_data.dart';
import 'package:kiostep_app/screens/cafe/cafe_done_screen.dart';
import 'package:kiostep_app/screens/common/credit_shop_screen.dart';
import 'package:material_ui/material_ui.dart';

/// 서버 대신 쓰는 가짜 크레딧 저장소. 가진 크레딧과 교환 기록을 기억한다.
class FakeCreditRepository extends CreditRepository {
  FakeCreditRepository(this.balance);

  int balance;
  int requests = 0;
  bool offline = false;
  CreditException? error;
  Completer<void>? pending;
  Completer<CreditSummary?>? nextRead;
  final List<CreditEntry> entries = [];

  final _products = [
    ShopProduct(
      id: 'naverpay-1000',
      brand: '네이버페이',
      name: '네이버페이 포인트 1,000원',
      cost: 1000,
      emoji: '💚',
    ),
    ShopProduct(
      id: 'gs25-3000',
      brand: 'GS25',
      name: 'GS25 모바일 상품권 3,000원',
      cost: 3000,
      emoji: '🏪',
    ),
  ];

  @override
  Future<CreditSummary?> fetch(int memberId) async {
    if (nextRead case final waiting?) return waiting.future;
    return offline
        ? null
        : CreditSummary(balance: balance, entries: List.of(entries));
  }

  @override
  Future<List<ShopProduct>?> products() async => _products;

  @override
  Future<ExchangeResult> exchange(int memberId, String productId) async {
    requests++;
    if (pending != null) await pending!.future;
    if (error != null) throw error!;
    final product = _products.firstWhere((p) => p.id == productId);
    balance -= product.cost;
    final code = 'KS-1111-2222-${3333 + entries.length}';
    entries.insert(
      0,
      CreditEntry(
        amount: -product.cost,
        type: 'EXCHANGE',
        description: product.name,
        createdAt: DateTime(2026, 11, 29),
        voucherCode: code,
      ),
    );
    return ExchangeResult(
      productName: product.name,
      voucherCode: code,
      balance: balance,
    );
  }
}

Future<void> tap(WidgetTester tester, String text) async {
  final f = find.text(text).first;
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> open(WidgetTester tester, Widget home) async {
  voice = FakeVoiceService();
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppSettingsScope(
      settings: AppSettings(),
      child: MaterialApp(theme: AppTheme.light(), home: home),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('크레딧은 천 단위로 끊어 적는다', () {
    expect(credits(0), '0 크레딧');
    expect(credits(100), '100 크레딧');
    expect(credits(12500), '12,500 크레딧');
  });

  test('F-CR02 오늘 미션으로 받은 기록이 있으면 오늘은 받은 것이다', () {
    CreditEntry entry(String type, DateTime at) =>
        CreditEntry(amount: 100, type: type, description: '', createdAt: at);
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    expect(
      CreditSummary(balance: 100, entries: [entry('MISSION', now)]).earnedToday,
      isTrue,
    );
    expect(
      CreditSummary(
        balance: 100,
        entries: [entry('MISSION', yesterday), entry('EXCHANGE', now)],
      ).earnedToday,
      isFalse,
    );
  });

  test('F-M03 서버가 준 회원 정보에서 크레딧과 나이 확인 상태를 읽는다', () {
    final member = Member.fromJson({
      'memberId': 3,
      'loginId': 'kim',
      'name': '김영희',
      'birthYear': 1955,
      'ageVerified': false,
      'ageVerifyExpired': true,
      'credit': 300,
    });
    expect(member.credit, 300);
    expect(member.ageVerified, isFalse);
    expect(member.ageVerifyExpired, isTrue);
    // 다시 확인하면 유효해지고, 크레딧은 그대로다.
    final again = member.withAgeVerified();
    expect(again.ageVerified, isTrue);
    expect(again.ageVerifyExpired, isFalse);
    expect(again.credit, 300);
  });

  testWidgets('F-CR03 크레딧샵: 모자란 교환권은 못 바꾸고, 바꾸면 크레딧이 줄고 내 교환권에 남는다', (
    tester,
  ) async {
    final repository = FakeCreditRepository(1500);
    await open(
      tester,
      CreditShopScreen(memberId: 1, ageVerified: true, repository: repository),
    );

    expect(find.text('1,500 크레딧'), findsOneWidget);
    expect(find.text('네이버페이 포인트'), findsOneWidget);
    expect(find.text('1,000원권'), findsOneWidget);
    expect(find.text('연습용 교환권으로 실제 매장에서는 사용할 수 없어요.'), findsOneWidget);
    expect(find.text('1,500 크레딧 부족'), findsOneWidget);
    expect(find.text('아직 바꾼 교환권이 없어요.'), findsOneWidget);
    // 모자란 교환권의 버튼은 눌리지 않는다.
    final buttons = tester.widgetList<FilledButton>(find.byType(FilledButton));
    expect(buttons.map((b) => b.onPressed != null), [true]);
    await tap(tester, '1,500 크레딧 부족');
    expect(repository.requests, 0);
    expect(find.text('교환권으로 바꿀까요?'), findsNothing);

    await tap(tester, '바꾸기');
    expect(find.text('교환권으로 바꿀까요?'), findsOneWidget);
    expect(find.text('교환 후 예상 잔액'), findsOneWidget);
    expect(find.text('500 크레딧'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '바꾸기').last);
    await tester.pumpAndSettle();
    expect(find.text('교환권으로 바꿨어요'), findsOneWidget);
    expect(find.text('KS-1111-2222-3333'), findsOneWidget);
    expect(find.textContaining('실제 매장에서는 사용할 수 없어요'), findsWidgets);
    expect(find.text('남은 크레딧'), findsOneWidget);
    await tap(tester, '확인');

    expect(find.text('500 크레딧'), findsOneWidget);
    expect(find.text('아직 바꾼 교환권이 없어요.'), findsNothing);
    expect(find.textContaining('KS-1111-2222-3333'), findsNothing);
    await tap(tester, '내 교환권');
    expect(find.textContaining('KS-1111-2222-3333'), findsOneWidget);
    expect(find.text('교환일 2026년 11월 29일'), findsOneWidget);
    await tap(tester, '내 교환권');
    expect(find.textContaining('KS-1111-2222-3333'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('F-CR03 나이 확인이 유효하지 않으면 크레딧이 있어도 바꿀 수 없다', (tester) async {
    await open(
      tester,
      CreditShopScreen(
        memberId: 1,
        ageVerified: false,
        repository: FakeCreditRepository(5000),
      ),
    );

    expect(find.textContaining('나이 확인 후 교환할 수 있어요'), findsOneWidget);
    final buttons = tester.widgetList<FilledButton>(find.byType(FilledButton));
    expect(buttons.where((b) => b.onPressed != null), isEmpty);
    expect(find.text('나이 확인 필요'), findsNWidgets(2));
  });

  testWidgets('잔액이 가격과 같으면 교환할 수 있고, 취소하면 요청을 보내지 않는다', (tester) async {
    final repository = FakeCreditRepository(1000);
    await open(
      tester,
      CreditShopScreen(memberId: 1, ageVerified: true, repository: repository),
    );
    await tap(tester, '바꾸기');
    expect(find.text('0 크레딧'), findsOneWidget);
    await tap(tester, '취소');
    expect(repository.requests, 0);
    expect(repository.balance, 1000);
    await tap(tester, '바꾸기');
    final submit = find.widgetWithText(FilledButton, '바꾸기').last;
    repository.pending = Completer<void>();
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(repository.requests, 1);
    expect(find.text('바꾸는 중…'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('바꾸는 중…'), findsOneWidget);
    repository.pending!.complete();
    await tester.pumpAndSettle();
    await tap(tester, '확인');
    expect(find.text('0 크레딧'), findsOneWidget);
    expect(find.text('바꾸기'), findsNothing);
    expect(repository.entries.length, 1);
  });

  testWidgets('조회와 교환 오류 후 다시 시도하며 인증 만료 응답은 추가 교환을 막는다', (tester) async {
    final repository = FakeCreditRepository(5000)..offline = true;
    await open(
      tester,
      CreditShopScreen(memberId: 1, ageVerified: true, repository: repository),
    );
    expect(find.text('서버에 연결하지 못했어요.'), findsOneWidget);
    repository.offline = false;
    await tap(tester, '다시 불러오기');
    expect(find.text('바꾸기'), findsNWidgets(2));
    repository.error = const CreditException('다시 시도해 주세요.', statusCode: 503);
    await tap(tester, '바꾸기');
    await tester.tap(find.widgetWithText(FilledButton, '바꾸기').last);
    await tester.pumpAndSettle();
    expect(find.text('다시 시도해 주세요.'), findsOneWidget);
    await tap(tester, '확인');
    expect(repository.balance, 5000);
    expect(repository.entries, isEmpty);
    repository.error = const CreditException(
      '나이를 다시 확인해 주세요.',
      statusCode: 403,
    );
    await tap(tester, '바꾸기');
    await tester.tap(find.widgetWithText(FilledButton, '바꾸기').last);
    await tester.pumpAndSettle();
    await tap(tester, '확인');
    expect(find.text('나이 확인 후 교환할 수 있어요.'), findsOneWidget);
    expect(find.text('바꾸기'), findsNothing);
    expect(repository.requests, 2);
    expect(find.text('나이 확인하기'), findsOneWidget);
  });

  testWidgets('새 상품에 없는 권면액은 만들지 않고 완료창은 서버가 반환한 잔액을 표시한다', (tester) async {
    final repository = FakeCreditRepository(4500);
    repository._products.add(
      const ShopProduct(
        id: 'book',
        brand: '동네 서점',
        name: '도서 교환권',
        cost: 1200,
        emoji: '',
      ),
    );
    await open(
      tester,
      CreditShopScreen(memberId: 1, ageVerified: true, repository: repository),
    );
    expect(find.text('도서 교환권'), findsOneWidget);
    expect(find.text('1,200원권'), findsNothing);
    expect(find.text('1,200 크레딧'), findsOneWidget);
    final button = find.byKey(const ValueKey('exchange-book'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('3,300 크레딧'), findsOneWidget);
    repository.balance += 200;
    await tester.tap(find.widgetWithText(FilledButton, '바꾸기').last);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('3,500 크레딧'),
      ),
      findsOneWidget,
    );
    await tap(tester, '확인');
    expect(find.text('3,500 크레딧'), findsOneWidget);
  });

  testWidgets('상점에서 기존 나이 확인창을 취소하면 그대로 머물고, 확인되면 바로 교환한다', (tester) async {
    final changes = <bool>[];
    final repo = FakeCreditRepository(1500);
    await open(
      tester,
      CreditShopScreen(
        memberId: 1,
        ageVerified: false,
        repository: repo,
        onAgeVerificationChanged: changes.add,
      ),
    );
    final shop = tester.state(find.byType(CreditShopScreen));
    await tap(tester, '나이 확인하기');
    expect(find.text('카메라로 확인하기'), findsOneWidget);
    await tap(tester, '건너뛰기');
    expect(tester.state(find.byType(CreditShopScreen)), same(shop));
    expect(changes, isEmpty);
    expect(find.text('바꾸기'), findsNothing);
    await tap(tester, '나이 확인하기');
    // 얼굴 확인창이 서버 인증 성공을 반환한 뒤의 상점 동작.
    Navigator.of(tester.element(find.text('카메라로 확인하기'))).pop(FaceCheckOutcome.verified);
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(find.text('나이 확인하기'), findsNothing);
    await tap(tester, '바꾸기');
    await tester.tap(find.widgetWithText(FilledButton, '바꾸기').last);
    await tester.pumpAndSettle();
    expect(find.text('교환권으로 바꿨어요'), findsOneWidget);
    expect(repo.requests, 1);
  });

  testWidgets('완료창 뒤 잔액과 수량은 조회 지연·실패에도 확정값을 유지하고 번호로 대조한다', (tester) async {
    final repo = FakeCreditRepository(1500);
    await open(
      tester,
      CreditShopScreen(memberId: 1, ageVerified: true, repository: repo),
    );
    expect(find.text('나이 확인하기'), findsNothing);
    await tap(tester, '바꾸기');
    final slow = Completer<CreditSummary?>();
    repo.nextRead = slow;
    repo.pending = Completer<void>();
    final submit = find.widgetWithText(FilledButton, '바꾸기').last;
    await tester.tap(submit);
    await tester.tap(submit);
    expect(repo.requests, 1);
    repo.pending!.complete();
    await tester.pumpAndSettle();
    final background = find.byType(CreditShopScreen, skipOffstage: false);
    Finder inShop(String text) => find.descendant(
      of: background,
      matching: find.text(text, skipOffstage: false),
      skipOffstage: false,
    );
    expect(find.text('교환권으로 바꿨어요'), findsOneWidget);
    expect(inShop('1개'), findsOneWidget);
    expect(inShop('500 크레딧'), findsOneWidget);
    expect(inShop('0개'), findsNothing);
    slow.complete(null);
    await tap(tester, '확인');
    repo.nextRead = Completer<CreditSummary?>()
      ..complete(const CreditSummary(balance: 1500, entries: []));
    await tap(tester, '내 교환권');
    expect(find.text('1개'), findsOneWidget);
    expect(find.text('500 크레딧'), findsOneWidget);
    expect(find.text('교환권 번호 KS-1111-2222-3333'), findsOneWidget);
    expect(find.textContaining('교환일'), findsNothing);
    await tap(tester, '내 교환권');
    repo.nextRead = null;
    await tap(tester, '내 교환권');
    expect(find.text('교환일 2026년 11월 29일'), findsOneWidget);
    expect(find.text('1개'), findsOneWidget);
    expect(find.text('교환권 번호 KS-1111-2222-3333'), findsOneWidget);
    expect(repo.requests, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('늦은 첫 조회가 두 번째로 발급된 교환권과 잔액을 덮어쓰지 않는다', (tester) async {
    final repo = FakeCreditRepository(2500);
    await open(
      tester,
      CreditShopScreen(memberId: 1, ageVerified: true, repository: repo),
    );
    Future<void> exchange() async {
      await tap(tester, '바꾸기');
      await tester.tap(find.widgetWithText(FilledButton, '바꾸기').last);
      await tester.pumpAndSettle();
      await tap(tester, '확인');
    }

    final first = Completer<CreditSummary?>();
    repo.nextRead = first;
    await exchange();
    final initial = CreditSummary(
      balance: repo.balance,
      entries: List.of(repo.entries),
    );
    repo.nextRead = null;
    await exchange();
    first.complete(initial);
    await tester.pumpAndSettle();
    expect(find.text('2개'), findsOneWidget);
    expect(find.text('500 크레딧'), findsOneWidget);
    expect(repo.requests, 2);
    await tap(tester, '내 교환권');
    for (final entry in repo.entries) {
      expect(find.text('교환권 번호 ${entry.voucherCode}'), findsOneWidget);
    }
  });

  test('인증 전에 시작한 회원 정보 조회는 나중에 성공한 인증을 되돌리지 않는다', () async {
    final previous = AuthRepository.current;
    addTearDown(() => AuthRepository.current = previous);
    const member = Member(
      memberId: 1,
      loginId: 'test',
      name: '연습',
      ageVerifyExpired: true,
    );
    AuthRepository.current = member;
    final request = Completer<void>();
    final allowResponse = Completer<void>();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          request.complete();
          await allowResponse.future;
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'memberId': 1,
                'loginId': 'test',
                'name': '연습',
                'ageVerified': false,
                'ageVerifyExpired': true,
              },
            ),
          );
        },
      ),
    );
    final result = AuthRepository(dio: dio).refresh();
    await request.future;
    final verified = member.withAgeVerified();
    AuthRepository.current = verified;
    allowResponse.complete();
    expect(await result, isNull);
    expect(AuthRepository.current, same(verified));
  });

  for (final (credit, text) in [
    (MissionCredit.earned, '100 크레딧을 받았어요!'),
    (MissionCredit.alreadyToday, '오늘 크레딧은 이미 받았어요'),
    (MissionCredit.notVerified, '크레딧은 받지 못했어요'),
  ]) {
    testWidgets('F-CR02 주문 완료 화면이 크레딧 결과를 알려 준다: $text', (tester) async {
      final order = CafeOrder(layout: CafeKioskLayout.standard)
        ..dining = DiningOption.dineIn
        ..cart.add(
          CartItem(
            item: MockCafeData.items.firstWhere((m) => m.id == 'mega-croffle'),
          ),
        );
      await open(
        tester,
        CafeDoneScreen(
          order: order,
          result: CafeDoneResult(
            orderNo: '12',
            payLabel: '카드 결제',
            grade: const MissionGrade(reasons: [], elapsedSec: 20),
            credit: credit,
            creditAmount: 100,
          ),
        ),
      );

      expect(find.text('미션 성공!'), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      if (credit == MissionCredit.notVerified) {
        expect(find.textContaining('나이 확인이 되지 않아서예요'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
