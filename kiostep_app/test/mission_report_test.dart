import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_report.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/screens/common/mission_history_screen.dart';
import 'package:kiostep_app/screens/common/mission_report_screen.dart';
import 'package:kiostep_app/widgets/stat_widgets.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Widget;

/// 서버 대신, 주소에 따라 정해 둔 통계나 기록 목록을 준다.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({required this.results, this.stats});

  final Object results;
  final Object? stats;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(options.path.endsWith('/stats') ? stats : results),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _step(String name, int ms, [int mistakes = 0]) => {
  'name': name,
  'durationMs': ms,
  'mistakeCount': mistakes,
};

Map<String, dynamic> _record({
  required String type,
  required String title,
  required String place,
  required bool success,
  required int sec,
  required String mode,
  required String at,
  String? reason,
  List<Map<String, dynamic>> steps = const [],
}) => {
  'missionId': '$type-$at',
  'businessType': type,
  'missionTitle': title,
  'placeName': place,
  'success': success,
  'elapsedSec': sec,
  'failReason': reason,
  'inputMode': mode,
  'createdAt': at,
  'steps': steps,
};

/// 미션 여덟 건(오래된 것부터). 서버는 최근 것부터 주므로 쓸 때 뒤집는다.
final _records = <Map<String, dynamic>>[
  _record(
    type: 'cafe',
    title: '아이스 아메리카노 한 잔',
    place: '메가MGC커피',
    success: false,
    sec: 150,
    mode: 'TOUCH',
    at: '2026-12-01T10:00:00',
    reason: '아이스로 골라야 해요.',
    steps: [
      _step('방법', 8000),
      _step('메뉴', 60000, 2),
      _step('옵션', 40000, 1),
      _step('결제', 20000),
    ],
  ),
  _record(
    type: 'cafe',
    title: '카페라떼 두 잔',
    place: '빽다방',
    success: true,
    sec: 110,
    mode: 'TOUCH',
    at: '2026-12-02T10:30:00',
    steps: [_step('방법', 6000), _step('메뉴', 45000, 1), _step('결제', 18000)],
  ),
  _record(
    type: 'train',
    title: '내일 서울에서 대전 가는 표',
    place: '서울역',
    success: true,
    sec: 130,
    mode: 'TOUCH',
    at: '2026-12-03T09:10:00',
    steps: [
      _step('도착역', 30000),
      _step('날짜', 15000, 1),
      _step('열차', 40000),
      _step('결제', 20000),
    ],
  ),
  _record(
    type: 'fastfood',
    title: '불고기버거 세트',
    place: '버거킹',
    success: false,
    sec: 80,
    mode: 'VOICE',
    at: '2026-12-05T14:05:00',
    reason: '음료를 콜라로 골라야 해요.\n포장으로 골라야 해요.',
    steps: [_step('방법', 5200), _step('메뉴', 30000, 1), _step('결제', 400)],
  ),
  _record(
    type: 'fastfood',
    title: '빅맥 세트',
    place: '맥도날드',
    success: true,
    sec: 70,
    mode: 'VOICE',
    at: '2026-12-07T15:20:00',
    steps: [_step('방법', 4000), _step('메뉴', 28000), _step('결제', 9000)],
  ),
  _record(
    type: 'train',
    title: '모레 부산에서 동대구 가는 보통 열차',
    place: '부산역',
    success: true,
    sec: 95,
    mode: 'TOUCH',
    at: '2026-12-08T11:00:00',
    steps: [_step('도착역', 20000), _step('열차', 35000), _step('결제', 15000)],
  ),
  _record(
    type: 'cafe',
    title: '따뜻한 유자차',
    place: '컴포즈커피',
    success: true,
    sec: 60,
    mode: 'TOUCH',
    at: '2026-12-09T13:00:00',
    steps: [_step('방법', 5000), _step('메뉴', 25000), _step('결제', 12000)],
  ),
  // 단계 기록이 없는 예전 모양의 기록.
  _record(
    type: 'hospital',
    title: '내과 접수',
    place: '키오병원',
    success: true,
    sec: 55,
    mode: 'VOICE',
    at: '2026-12-11T09:40:00',
  ),
];

void main() {
  MissionReport report() => MissionReport.from([
    for (final r in _records.reversed) MissionRecord.fromJson(r),
  ], name: '김연습');

  test('보고서 요약: 성공률, 평균 시간, 실수 합계, 기간', () {
    final r = report();
    expect(r.total, 8);
    expect(r.success, 6);
    expect(r.successRate, 75);
    expect(r.avgSec, 94); // (150+110+130+80+70+95+60+55) / 8 = 93.75
    expect(r.mistakes, 6);
    expect(r.period, '12월 1일 ~ 12월 11일');
    expect(r.headline, '미션 8번 중 6번 성공했어요. 조금만 더 연습하면 돼요.');
    expect(r.shareText, contains('김연습 님'));
  });

  test('실수가 많았던 곳과 오래 걸린 단계는 업종·단계별로 모은다', () {
    final r = report();
    // 카페 메뉴 3번(2+1), 그다음은 실수 1번인 곳들 가운데 오래 걸린 순서.
    expect(r.mistakeSpots.first.label, '카페 · 메뉴');
    expect(r.mistakeSpots.first.mistakes, 3);
    expect(r.mistakeSpots.map((s) => s.label), [
      '카페 · 메뉴',
      '카페 · 옵션',
      '패스트푸드 · 메뉴',
      '기차 · 날짜',
    ]);
    // 카페 메뉴 평균 (60+45+25)/3 = 43.3초
    expect(r.slowSteps.first.label, '카페 · 메뉴');
    expect(r.slowSteps.first.avgSec, closeTo(43.3, 0.1));
    expect(r.slowSteps.length, 3);
  });

  test('걸린 시간 변화, 방식별 기록, 추천, 미션별 기록', () {
    final r = report();
    expect(r.trend.length, 8);
    expect(r.timeChange, '처음보다 1분 35초 빨라졌어요');

    final voice = r.modeOf(InputMode.voice), touch = r.modeOf(InputMode.touch);
    expect((voice.total, voice.success, voice.mistakes), (3, 2, 1));
    expect((touch.total, touch.success, touch.mistakes), (5, 4, 5));

    expect(r.tips.length, 3);
    expect(r.tips[0], contains("카페의 '메뉴' 단계"));
    expect(r.tips[1], "실패한 '불고기버거 세트' 미션에 다시 도전해 보세요.");
    expect(r.tips[2], contains('버튼으로 할 때 더 잘하세요')); // 성공률 80% > 67%

    // 미션별 기록은 최근 네 건, 나머지는 '외 4개'.
    expect(r.latest.length, 4);
    expect(r.latest.first.title, '내과 접수');
    expect(r.latest.last.title, '빅맥 세트');
    expect(r.moreCount, 4);
  });

  test('한 번뿐이거나 실수가 없으면 그에 맞는 말을 한다', () {
    final r = MissionReport.from([
      MissionRecord.fromJson(_records.last),
    ], name: '김연습');
    expect(r.period, '12월 11일');
    expect(r.timeChange, isNull);
    expect(r.mistakeSpots, isEmpty);
    expect(r.slowSteps, isEmpty);
    expect(r.headline, contains('아주 잘하고 있어요!'));
    expect(r.tips, ['버튼으로 하기로도 도전해 보세요. 화면을 눌러서 고르면 돼요.']);
  });

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(384, 832) * 2;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    AuthRepository.current = const Member(
      memberId: 1,
      loginId: 'tester',
      name: '김연습',
    );
    addTearDown(() => AuthRepository.current = null);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(theme: AppTheme.light(), home: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  MissionRepository repo({Object? stats}) => MissionRepository(
    dio: Dio()
      ..httpClientAdapter = _FakeAdapter(
        results: _records.reversed.toList(),
        stats: stats,
      ),
  );

  testWidgets('통계 보내기: 세 쪽을 미리 보여 주고, 보내기를 누르면 사진 세 장을 넘긴다', (tester) async {
    List<Uint8List>? sent;
    String? sentText;
    await open(
      tester,
      MissionReportScreen(
        repository: repo(),
        sharer: (pages, text) async {
          sent = pages;
          sentText = text;
        },
      ),
    );

    // 1쪽 요약
    expect(find.text('김연습 님의 연습 결과'), findsOneWidget);
    expect(
      find.text('12월 1일 ~ 12월 11일 기록', skipOffstage: false),
      findsNWidgets(3),
    );
    expect(
      find.textContaining('성공률 75%', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('실수가 많았던 곳'), findsOneWidget);
    expect(find.text('카페 · 메뉴'), findsNWidgets(2)); // 실수, 오래 걸린 단계
    expect(find.text('3번'), findsOneWidget);
    // 2쪽 시간 변화와 추천(화면 아래에 있어도 그려져 있어야 사진이 된다)
    expect(
      find.textContaining('처음보다 1분 35초 빨라졌어요', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('다음 연습 추천', skipOffstage: false), findsOneWidget);
    // 3쪽 미션별 기록
    expect(find.text('미션별 기록', skipOffstage: false), findsOneWidget);
    expect(find.text('내과 접수', skipOffstage: false), findsOneWidget);
    expect(find.text('빅맥 세트', skipOffstage: false), findsOneWidget);
    expect(find.text('외 4개 미션', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 사진 만들기는 진짜 시간이 걸리는 일이라 runAsync 안에서 누른다.
    await tester.runAsync(() async {
      await tester.tap(find.text('카카오톡으로 보내기'));
      for (var i = 0; i < 200 && sent == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await tester.pumpAndSettle();

    expect(sent, isNotNull);
    expect(sent!.length, 3);
    for (final png in sent!) {
      // PNG 머리글과 가로 1080픽셀(360 × 3).
      expect(png.sublist(1, 4), 'PNG'.codeUnits);
      final size = ByteData.sublistView(png);
      expect(size.getUint32(16), 1080);
      // 한 장이 휴대폰 화면 하나(세로가 가로의 2.3배)를 넘지 않는다.
      expect(size.getUint32(20), lessThan(1080 * 2.3));
    }
    expect(sentText, contains('미션 8번 중 6번 성공'));
    // 다 보내면 버튼이 다시 살아난다.
    expect(find.text('카카오톡으로 보내기'), findsOneWidget);
  });

  testWidgets('통계 보내기: 기록이 없으면 보낼 것이 없다고 알려 준다', (tester) async {
    await open(
      tester,
      MissionReportScreen(
        repository: MissionRepository(
          dio: Dio()..httpClientAdapter = _FakeAdapter(results: const []),
        ),
      ),
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is RecordText && w.text.startsWith('아직 보낼 미션 기록이 없어요.'),
      ),
      findsOneWidget,
    );
    expect(find.text('카카오톡으로 보내기'), findsNothing);
  });

  testWidgets('미션 통계 화면의 "카카오톡으로 보내기"로 보내기 화면을 연다', (tester) async {
    await open(
      tester,
      MissionHistoryScreen(
        repository: repo(
          stats: {
            'summary': {'total': 8, 'success': 6, 'avgSec': 94},
            'recent': [
              {'elapsedSec': 150, 'success': false, 'date': '2026-12-01'},
              {'elapsedSec': 55, 'success': true, 'date': '2026-12-11'},
            ],
            'weekly': [],
            'steps': [],
            'failReasons': [],
            'byInput': [],
          },
        ),
      ),
    );
    final button = find.byWidgetPredicate(
      (w) => w is RecordText && w.text == '카카오톡으로 보내기',
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(MissionReportScreen), findsOneWidget);
    expect(find.text('김연습 님의 연습 결과'), findsOneWidget);
  });
}
