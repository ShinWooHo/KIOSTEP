import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/common/mission_detail_stats_screen.dart';
import 'package:kiostep_app/widgets/stat_widgets.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

/// 통계(/stats)와 기록(/results)을 주소에 따라 따로 준다.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({required this.stats, required this.records});

  final Map<String, dynamic> stats;
  final List<Map<String, dynamic>> records;

  @override
  Future<ResponseBody> fetch(
      RequestOptions options,
      Stream<Uint8List>? requestStream,
      Future<void>? cancelFuture,
      ) async => ResponseBody.fromString(
    jsonEncode(options.path.endsWith('/stats') ? stats : records),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

/// RecordText는 글자 사이에 줄바꿈 막는 글자를 넣으므로, 원래 글로 찾는다.
Finder recordText(String text) =>
    find.byWidgetPredicate((w) => w is RecordText && w.text == text);

void main() {
  const drink = '음료를 콜라로 골라야 해요.';
  final stats = <String, dynamic>{
    'summary': {'total': 3, 'success': 1, 'avgSec': 70},
    'recent': [],
    'weekly': [],
    'steps': [],
    'failReasons': [
      {'reason': drink, 'count': 2},
    ],
    'byInput': [],
  };
  Map<String, dynamic> record(
      String id,
      String type,
      String title,
      String at, {
        String? place,
        String? fail,
      }) => {
    'missionId': id,
    'businessType': type,
    'missionTitle': title,
    'placeName': place,
    'success': fail == null,
    'elapsedSec': 60,
    'failReason': fail,
    'createdAt': at,
  };
  final records = [
    record(
      'ai-fastfood-1',
      'fastfood',
      '불고기버거 세트',
      '2026-12-07T14:05:00',
      place: '버거킹',
      fail: drink,
    ),
    record(
      'ai-fastfood-2',
      'fastfood',
      '빅맥 세트',
      '2026-12-05T10:12:00',
      place: '맥도날드',
      fail: '$drink\n포장으로 골라야 해요.',
    ),
    record('ai-train-1', 'train', '대전 가는 표', '2026-12-06T09:00:00'),
  ];

  Future<void> open(WidgetTester tester, {BusinessType? type}) async {
    tester.view.physicalSize = const Size(1080, 2400);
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
        child: MaterialApp(
          theme: AppTheme.light(),
          home: MissionDetailStatsScreen(
            type: type,
            repository: MissionRepository(
              dio: Dio()
                ..httpClientAdapter = _FakeAdapter(
                  stats: stats,
                  records: records,
                ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('날짜별 탭: 고른 업종의 도전을 날짜와 시간 순서로 보여 준다', (tester) async {
    await open(tester, type: BusinessType.fastfood);
    await tester.tap(recordText('날짜별'));
    await tester.pumpAndSettle();

    expect(recordText('2026년 12월 7일 (월)'), findsOneWidget);
    expect(recordText('2026년 12월 5일 (토)'), findsOneWidget);
    expect(recordText('불고기버거 세트'), findsOneWidget);
    expect(recordText('빅맥 세트'), findsOneWidget);
    expect(recordText('오후 2:05'), findsOneWidget);
    // 기차 기록은 패스트푸드를 골랐으니 보이지 않는다.
    expect(recordText('대전 가는 표'), findsNothing);
    // 최근 것이 위에 온다.
    expect(
      tester.getTopLeft(recordText('불고기버거 세트')).dy,
      lessThan(tester.getTopLeft(recordText('빅맥 세트')).dy),
    );
  });

  testWidgets('실수 탭: 자주 틀린 점마다 언제, 어디서 틀렸는지 보여 준다', (tester) async {
    await open(tester);
    await tester.tap(recordText('실수'));
    await tester.pumpAndSettle();

    expect(recordText(drink), findsOneWidget);
    expect(recordText('12월 7일 (월) 오후 2:05 · 패스트푸드 · 버거킹'), findsOneWidget);
    expect(recordText('12월 5일 (토) 오전 10:12 · 패스트푸드 · 맥도날드'), findsOneWidget);
  });
}