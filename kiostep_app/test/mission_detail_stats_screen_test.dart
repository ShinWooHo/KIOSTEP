import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/common/mission_detail_stats_screen.dart';
import 'package:kiostep_app/widgets/stat_widgets.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

/// 서버 대신 정해 둔 통계를 주고, 어떤 주소로 물었는지 남긴다.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.body);

  final Map<String, dynamic> body;
  RequestOptions? asked;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    asked = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final json = <String, dynamic>{
    'summary': {'total': 3, 'success': 2, 'avgSec': 70},
    'recent': [
      {'elapsedSec': 100, 'success': false, 'date': '2026-11-20'},
      {'elapsedSec': 70, 'success': true, 'date': '2026-11-25'},
      {'elapsedSec': 40, 'success': true, 'date': '2026-11-27'},
    ],
    'weekly': [
      {'weekStart': '2026-11-16', 'total': 1, 'success': 0},
      {'weekStart': '2026-11-23', 'total': 2, 'success': 2},
    ],
    'steps': [
      {'name': '방법', 'tries': 3, 'avgSec': 5.2, 'mistakes': 1},
      {'name': '메뉴', 'tries': 3, 'avgSec': 30.5, 'mistakes': 2},
      {'name': '결제', 'tries': 3, 'avgSec': 12, 'mistakes': 2},
    ],
    'failReasons': [
      {'reason': '"매장에서 먹어요"를 골라야 해요.', 'count': 1},
    ],
    'byInput': [
      {
        'mode': 'VOICE',
        'total': 1,
        'success': 1,
        'avgSec': 40,
        'mistakes': 0,
        'voiceRetry': 2,
        'steps': [
          {'name': '메뉴', 'tries': 1, 'avgSec': 20.0, 'mistakes': 0},
        ],
      },
      {
        'mode': 'TOUCH',
        'total': 2,
        'success': 1,
        'avgSec': 85,
        'mistakes': 5,
        'voiceRetry': 0,
        'steps': [
          {'name': '메뉴', 'tries': 2, 'avgSec': 35.0, 'mistakes': 2},
        ],
      },
    ],
  };

  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  testWidgets('자세한 통계: 요약 · 단계별 · 실수 · 입력 방식 탭', (tester) async {
    voice = FakeVoiceService();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    AuthRepository.current = const Member(
      memberId: 1,
      loginId: 'tester',
      name: '김연습',
    );
    addTearDown(() => AuthRepository.current = null);

    final adapter = _FakeAdapter(json);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: MissionDetailStatsScreen(
            type: BusinessType.cafe,
            repository: MissionRepository(
              dio: Dio()..httpClientAdapter = adapter,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 요약: 숫자 세 개, 꺾은선 그래프, 주별 성공률
    expect(adapter.asked!.queryParameters, {
      'memberId': 1,
      'businessType': 'cafe',
    });
    expect(find.text('3번'), findsOneWidget);
    expect(find.text('67%'), findsOneWidget);
    expect(find.text('1분 10초'), findsOneWidget);
    expect(find.text('이전보다 30초 짧게 걸렸어요.'), findsOneWidget);
    expect(find.byType(TimeLineChart), findsOneWidget);
    expect(find.text('100% (2/2)'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 단계별: 가장 오래 걸리고 실수도 많은 단계(메뉴)
    await tap(tester, '단계별');
    expect(find.text('메뉴에서 가장 오래 걸리고, 실수도 가장 많아요.'), findsOneWidget);
    expect(find.text('30.5초'), findsOneWidget);
    expect(find.text('0.7번'), findsNWidgets(2)); // 메뉴·결제 2/3
    expect(tester.takeException(), isNull);

    // 실수: 자주 틀린 점과 방식별 아쉬운 점
    await tap(tester, '실수');
    expect(find.text('"매장에서 먹어요"를 골라야 해요.'), findsOneWidget);
    expect(find.text('2번'), findsOneWidget); // 다시 말한 횟수
    expect(find.text('5번'), findsOneWidget); // 버튼으로 할 때 실수
    expect(tester.takeException(), isNull);

    // 입력 방식: 성공률·시간·실수 비교와 단계별 표
    await tap(tester, '입력 방식');
    expect(find.text('말로 할 때 성공률이 높아요'), findsOneWidget);
    expect(find.text('말로 1번, 버튼으로 2번 해 봤어요'), findsOneWidget);
    expect(find.text('100% (1/1)'), findsOneWidget);
    expect(find.text('50% (1/2)'), findsOneWidget);
    expect(find.text('메뉴에서 차이가 커요'), findsOneWidget);
    expect(find.text('15초'), findsOneWidget); // 메뉴 20초 대 35초
    expect(tester.takeException(), isNull);

    // 업종을 바꾸면 그 업종으로 다시 묻는다.
    await tap(tester, BusinessType.cafe.label);
    await tap(tester, BusinessType.train.label);
    expect(adapter.asked!.queryParameters, {
      'memberId': 1,
      'businessType': 'train',
    });
  });

  testWidgets('성공률 막대의 기준은 두 방식 중 큰 값이 아니라 100퍼센트다', (tester) async {
    voice = FakeVoiceService();
    AuthRepository.current = const Member(
      memberId: 1,
      loginId: 'tester',
      name: '김연습',
    );
    addTearDown(() => AuthRepository.current = null);
    final data = jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
    data['byInput'][0]['total'] = 2;
    data['byInput'][1]['total'] = 4;
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: MissionDetailStatsScreen(
            repository: MissionRepository(
              dio: Dio()..httpClientAdapter = _FakeAdapter(data),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, '입력 방식');
    final bars = tester.widgetList<StatBar>(find.byType(StatBar));
    expect(bars.firstWhere((b) => b.value == '50% (1/2)').fraction, .5);
    expect(bars.firstWhere((b) => b.value == '25% (1/4)').fraction, .25);
  });
}
