import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/mission_stats.dart';
import 'package:kiostep_app/data/models.dart';

/// 서버 대신 정해 둔 답을 주고, 어떤 주소로 물었는지 남긴다.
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

/// F-MS04 내 미션 통계 읽기.
void main() {
  // 서버 응답 모양 그대로(카페 3번: 버튼 2번, 말로 1번).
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
        'mode': 'VOICE', 'total': 1, 'success': 1, 'avgSec': 40,
        'mistakes': 0, 'voiceRetry': 2, 'steps': [],
      },
      {
        'mode': 'TOUCH', 'total': 2, 'success': 1, 'avgSec': 85,
        'mistakes': 5, 'voiceRetry': 0,
        'steps': [
          {'name': '메뉴', 'tries': 2, 'avgSec': 35.0, 'mistakes': 2},
        ],
      },
    ],
  };

  test('서버 응답을 읽는다', () {
    final s = MissionStats.fromJson(json);
    expect(s.total, 3);
    expect(s.successRate, 67);
    expect(s.recent.last.date, DateTime(2026, 11, 27));
    expect(s.weekly.last.successRate, 100);
    expect(s.steps[2].avgSec, 12.0); // 정수로 와도 소수로 읽는다
    expect(s.failReasons.single.count, 1);
    expect(s.inputOf(InputMode.voice)!.voiceRetry, 2);
    expect(s.inputOf(InputMode.touch)!.steps.single.name, '메뉴');
  });

  test('처음과 마지막 시간, 가장 어려운 단계, 더 잘한 방식을 고른다', () {
    final s = MissionStats.fromJson(json);
    expect(s.firstSec, 100);
    expect(s.latestSec, 40);
    // 실수가 같으면(메뉴 2, 결제 2) 더 오래 걸린 메뉴.
    expect(s.hardestStep!.name, '메뉴');
    // 성공률 100% 대 50%.
    expect(s.betterMode, InputMode.voice);
  });

  test('기록이 적으면 비교하지 않는다', () {
    final s = MissionStats.fromJson({
      'summary': {'total': 1, 'success': 1, 'avgSec': 30},
      'recent': [
        {'elapsedSec': 30, 'success': true, 'date': '2026-11-27'},
      ],
      'weekly': [],
      'steps': [
        {'name': '메뉴', 'tries': 1, 'avgSec': 20.0, 'mistakes': 0},
      ],
      'failReasons': [],
      'byInput': [
        {
          'mode': 'VOICE', 'total': 0, 'success': 0, 'avgSec': 0,
          'mistakes': 0, 'voiceRetry': 0, 'steps': [],
        },
        {
          'mode': 'TOUCH', 'total': 1, 'success': 1, 'avgSec': 30,
          'mistakes': 0, 'voiceRetry': 0, 'steps': [],
        },
      ],
    });
    expect(s.firstSec, isNull);
    expect(s.hardestStep, isNull);
    expect(s.betterMode, isNull);
  });

  test('업종을 고르면 businessType을 붙여서 묻는다', () async {
    final adapter = _FakeAdapter(json);
    final repo = MissionRepository(dio: Dio()..httpClientAdapter = adapter);

    final s = await repo.fetchStats(1, type: BusinessType.train);
    expect(s!.total, 3);
    expect(adapter.asked!.path, '/api/missions/stats');
    expect(adapter.asked!.queryParameters, {
      'memberId': 1,
      'businessType': 'train',
    });

    await repo.fetchStats(1);
    expect(adapter.asked!.queryParameters, {'memberId': 1});
  });
}