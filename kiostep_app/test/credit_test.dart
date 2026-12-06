import 'package:flutter_test/flutter_test.dart';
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
  final List<CreditEntry> entries = [];

  static const _products = [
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
  Future<CreditSummary?> fetch(int memberId) async =>
      CreditSummary(balance: balance, entries: List.of(entries));

  @override
  Future<List<ShopProduct>?> products() async => _products;

  @override
  Future<ExchangeResult> exchange(int memberId, String productId) async {
    final product = _products.firstWhere((p) => p.id == productId);
    balance -= product.cost;
    entries.insert(
      0,
      CreditEntry(
        amount: -product.cost,
        type: 'EXCHANGE',
        description: product.name,
        createdAt: DateTime(2026, 11, 29),
        voucherCode: 'KS-1111-2222-3333',
      ),
    );
    return ExchangeResult(
      productName: product.name,
      voucherCode: 'KS-1111-2222-3333',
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
    expect(find.text('네이버페이 포인트 1,000원'), findsOneWidget);
    expect(find.text('3,000 크레딧 · 1,500 크레딧 모자라요'), findsOneWidget);
    expect(find.text('아직 바꾼 교환권이 없어요.'), findsOneWidget);
    // 모자란 교환권의 버튼은 눌리지 않는다.
    final buttons = tester.widgetList<FilledButton>(find.byType(FilledButton));
    expect(buttons.map((b) => b.onPressed != null), [true, false]);

    await tap(tester, '바꾸기');
    expect(find.text('네이버페이 포인트 1,000원으로 바꿀까요?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '바꾸기').last);
    await tester.pumpAndSettle();
    expect(find.text('교환권으로 바꿨어요'), findsOneWidget);
    expect(find.text('KS-1111-2222-3333'), findsOneWidget);
    expect(find.textContaining('실제 매장에서는 쓸 수 없어요'), findsOneWidget);
    await tap(tester, '확인');

    expect(find.text('500 크레딧'), findsOneWidget);
    expect(find.text('아직 바꾼 교환권이 없어요.'), findsNothing);
    expect(find.textContaining('KS-1111-2222-3333'), findsOneWidget);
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

    expect(find.textContaining('얼굴로 나이를 확인한 뒤에 바꿀 수 있어요'), findsOneWidget);
    final buttons = tester.widgetList<FilledButton>(find.byType(FilledButton));
    expect(buttons.every((b) => b.onPressed == null), isTrue);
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

      expect(find.text('🎉 미션 성공!'), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      if (credit == MissionCredit.notVerified) {
        expect(find.textContaining('나이 확인이 되지 않아서예요'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
