import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/common/mission_history_screen.dart';
import 'package:kiostep_app/screens/common/mission_record_list_screen.dart';
import 'package:kiostep_app/widgets/stat_widgets.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

/// 서버 대신 정해 둔 기록 목록을 준다.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.body);

  final Object body;

  @override
  Future<ResponseBody> fetch(
      RequestOptions options,
      Stream<Uint8List>? requestStream,
      Future<void>? cancelFuture,
      ) async => ResponseBody.fromString(
    jsonEncode(body),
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
  final fastfood = <String, dynamic>{
    'missionId': 'ai-fastfood-1795',
    'businessType': 'fastfood',
    'missionTitle': '불고기버거 세트',
    'missionGoal': '버거킹에서 불고기버거 세트를 콜라로 포장해 가세요.',
    'placeName': '버거킹',
    'success': false,
    'elapsedSec': 80,
    'failReason': '음료를 콜라로 골라야 해요.\n포장으로 골라야 해요.',
    'inputMode': 'VOICE',
    'createdAt': '2026-12-07T14:05:00',
    'steps': [
      {
        'order': 1,
        'name': '메뉴',
        'durationMs': 5200,
        'mistakeCount': 0,
        'touchCount': 2,
        'voiceTry': 3,
        'voiceOk': 2,
      },
      {
        'order': 2,
        'name': '음료',
        'durationMs': 400,
        'mistakeCount': 1,
        'touchCount': 1,
        'voiceTry': 0,
        'voiceOk': 0,
      },
    ],
  };

  test('기록 한 건에 업종, 미션 내용, 가게, 방식, 단계별 기록이 담긴다', () {
    final r = MissionRecord.fromJson(fastfood);
    expect(r.type, BusinessType.fastfood);
    expect(r.title, '불고기버거 세트');
    expect(r.placeName, '버거킹');
    expect(r.inputMode, InputMode.voice);
    expect(r.steps.map((s) => s.name), ['메뉴', '음료']);
    expect(r.steps[1].mistakes, 1);
  });

  test('예전 기록(미션 내용과 단계가 없는 기록)도 읽힌다', () {
    final r = MissionRecord.fromJson({
      'missionId': 'cafe1',
      'businessType': 'cafe',
      'success': true,
      'elapsedSec': 42,
      'createdAt': '2026-11-27T21:36:48.675455',
    });
    expect(r.title, isNull);
    expect(r.inputMode, isNull);
    expect(r.steps, isEmpty);
  });

  test('날짜와 시각은 어르신이 읽기 쉬운 말로 쓴다', () {
    expect(recordDateText(DateTime(2026, 12, 7)), '2026년 12월 7일 (월)');
    expect(recordClockText(DateTime(2026, 12, 7, 14, 5)), '오후 2:05');
    expect(recordClockText(DateTime(2026, 12, 7, 0, 30)), '오전 12:30');
    expect(stepTimeText(400), '1초');
    expect(stepTimeText(63000), '1분 3초');
  });

  testWidgets('지난 기록: 미션마다 날짜·시간, 업종·가게, 미션 내용, 틀린 곳, 단계별 기록을 보여 준다', (
      tester,
      ) async {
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
          home: MissionRecordListScreen(
            repository: MissionRepository(
              dio: Dio()..httpClientAdapter = _FakeAdapter([fastfood]),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(recordText('2026년 12월 7일 (월)'), findsOneWidget);
    expect(recordText('패스트푸드 · 버거킹'), findsOneWidget);
    expect(recordText('불고기버거 세트'), findsOneWidget);
    expect(recordText('오후 2:05'), findsOneWidget);
    expect(recordText('말로 하기'), findsOneWidget);
    expect(
      recordText('미션 · 버거킹에서 불고기버거 세트를 콜라로 포장해 가세요.'),
      findsOneWidget,
    );
    expect(recordText('틀린 곳 · 음료를 콜라로 골라야 해요.'), findsOneWidget);
    expect(recordText('틀린 곳 · 포장으로 골라야 해요.'), findsOneWidget);

    // 단계별 기록은 눌러야 펼쳐진다.
    expect(recordText('음료 · 실수 1번'), findsNothing);
    await tester.tap(recordText('단계별 기록 보기'));
    await tester.pumpAndSettle();
    expect(recordText('메뉴'), findsOneWidget);
    expect(recordText('5초 · 2번 누름 · 말 3번 중 2번 알아들음'), findsOneWidget);
    expect(recordText('음료 · 실수 1번'), findsOneWidget);
    expect(recordText('1초 · 1번 누름'), findsOneWidget);
    expect(recordText('단계별 기록 접기'), findsOneWidget);

    // 맨 위 '통계 보기'로 미션 통계 화면을 연다.
    await tester.tap(recordText('통계 보기'));
    await tester.pumpAndSettle();
    expect(find.byType(MissionHistoryScreen), findsOneWidget);
  });

  testWidgets('지난 기록: 업종을 고르면 그 업종의 기록만 보인다', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    AuthRepository.current = const Member(
      memberId: 1,
      loginId: 'tester',
      name: '김연습',
    );
    addTearDown(() => AuthRepository.current = null);
    final train = <String, dynamic>{
      'missionId': 'ai-train-1795',
      'businessType': 'train',
      'missionTitle': '대전 가는 표',
      'success': true,
      'elapsedSec': 60,
      'createdAt': '2026-12-06T10:00:00',
    };

    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: MissionRecordListScreen(
            repository: MissionRepository(
              dio: Dio()..httpClientAdapter = _FakeAdapter([fastfood, train]),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(recordText('도전 2회'), findsOneWidget);
    expect(recordText('대전 가는 표'), findsOneWidget);

    await tester.tap(recordText('전체 업종').first);
    await tester.pumpAndSettle();
    await tester.tap(recordText('기차').last);
    await tester.pumpAndSettle();
    expect(recordText('도전 1회'), findsOneWidget);
    expect(recordText('대전 가는 표'), findsOneWidget);
    expect(recordText('불고기버거 세트'), findsNothing);

    await tester.tap(recordText('기차').first);
    await tester.pumpAndSettle();
    await tester.tap(recordText('영화관').last);
    await tester.pumpAndSettle();
    expect(recordText('도전 0회'), findsOneWidget);
    expect(recordText('영화관 기록이 아직 없어요.\n다른 업종을 골라 보세요.'), findsOneWidget);
  });
}