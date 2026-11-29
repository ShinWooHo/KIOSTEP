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
import 'package:kiostep_app/screens/common/mission_history_screen.dart';
import 'package:kiostep_app/screens/common/mission_record_list_screen.dart';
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
    'weekly': [],
    'steps': [
      {'name': '방법', 'tries': 3, 'avgSec': 5.2, 'mistakes': 0},
      {'name': '메뉴', 'tries': 3, 'avgSec': 30.5, 'mistakes': 2},
    ],
    'failReasons': [],
    'byInput': [
      {
        'mode': 'VOICE', 'total': 1, 'success': 1, 'avgSec': 40,
        'mistakes': 0, 'voiceRetry': 0, 'steps': [],
      },
      {
        'mode': 'TOUCH', 'total': 2, 'success': 1, 'avgSec': 85,
        'mistakes': 2, 'voiceRetry': 0, 'steps': [],
      },
    ],
  };

  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  testWidgets('내 미션 기록: 성공 도장, 빨라진 시간, 어려운 단계, 잘한 방식', (tester) async {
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
          home: MissionHistoryScreen(
            repository: MissionRepository(
              dio: Dio()..httpClientAdapter = adapter,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('김연습님,\n잘하고 있어요!'), findsOneWidget);
    expect(find.text('3번 중 2번 성공했어요'), findsOneWidget);
    expect(find.text('처음보다 1분 빨라졌어요'), findsOneWidget);
    expect(find.text('메뉴 단계가 조금 어려워요'), findsOneWidget);
    expect(find.text('말로 할 때 더 잘했어요'), findsOneWidget);
    expect(adapter.asked!.queryParameters, {'memberId': 1}); // 처음엔 전체
    expect(tester.takeException(), isNull); // 화면 넘침 등 오류 없음

    // 업종을 고르면 그 업종만 다시 묻는다.
    await tap(tester, '기차');
    expect(adapter.asked!.queryParameters, {
      'memberId': 1,
      'businessType': 'train',
    });

    // 아래 버튼으로 지난 기록 목록을 본다.
    await tap(tester, '지난 기록 모두 보기');
    expect(find.byType(MissionRecordListScreen), findsOneWidget);
  });
}