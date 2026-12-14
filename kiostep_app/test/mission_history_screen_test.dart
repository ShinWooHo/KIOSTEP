import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart'
    show ValueKey, Scrollable, Center, SizedBox, TextStyle, TextSelection;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/data/mission_stats.dart';
import 'package:kiostep_app/widgets/stat_widgets.dart';
import 'package:kiostep_app/screens/common/mission_detail_stats_screen.dart';
import 'package:kiostep_app/screens/common/mission_history_screen.dart';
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

class _SummaryVoice extends FakeVoiceService {
  String? last;
  @override
  Future<void> speak(String text) async {
    last = text;
  }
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
        'mode': 'VOICE',
        'total': 1,
        'success': 1,
        'avgSec': 40,
        'mistakes': 0,
        'voiceRetry': 0,
        'steps': [],
      },
      {
        'mode': 'TOUCH',
        'total': 2,
        'success': 1,
        'avgSec': 85,
        'mistakes': 2,
        'voiceRetry': 0,
        'steps': [],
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
    final speaker = _SummaryVoice();
    voice = speaker;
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

    expect(find.text('김연습 님의 연습 결과'), findsOneWidget);
    expect(find.text('3회'), findsOneWidget);
    expect(find.text('2회'), findsOneWidget);
    expect(find.text('성공'), findsNWidgets(2));
    expect(find.text('실패'), findsOneWidget);
    expect(find.bySemanticsLabel('1번째 도전, 실패'), findsOneWidget);
    expect(find.text('이전보다 30초 짧게 걸렸어요.'), findsOneWidget);
    await tap(tester, '읽어 주기');
    expect(
      speaker.last,
      contains('최근 도전 중 성공한 미션 기준. 첫 성공 1분 10초. 최근 성공 40초. 이전보다 30초 짧게 걸렸어요.'),
    );
    expect(find.text('어려운 단계는 업종을 선택하면 확인할 수 있어요'), findsOneWidget);
    expect(find.text('말로 할 때 성공률이 높아요'), findsOneWidget);
    expect(adapter.asked!.queryParameters, {'memberId': 1}); // 처음엔 전체
    expect(tester.takeException(), isNull); // 화면 넘침 등 오류 없음

    // 업종을 고르면 그 업종만 다시 묻는다.
    await tap(tester, '전체 업종');
    await tap(tester, '기차');
    expect(adapter.asked!.queryParameters, {
      'memberId': 1,
      'businessType': 'train',
    });

    expect(find.text('메뉴 단계가 조금 어려워요'), findsOneWidget);
  });

  testWidgets('최근 실제 기록만 순서대로 찍고 누적 횟수는 모두 표시한다', (tester) async {
    voice = FakeVoiceService();
    AuthRepository.current = const Member(
      memberId: 1,
      loginId: 'tester',
      name: '김연습',
    );
    addTearDown(() => AuthRepository.current = null);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final count in [0, 1, 5, 10, 14]) {
      final finished = List.generate(count, (i) => i.isEven);
      // 서버는 누적 요약과 별도로 최근 열 건만 오래된 순서대로 보낸다.
      final offset = count > 10 ? count - 10 : 0;
      final recent = finished.skip(offset).toList();
      final body = <String, dynamic>{
        'summary': {
          'total': count,
          'success': finished.where((ok) => ok).length,
          'avgSec': count == 0 ? 0 : 40,
        },
        'recent': [
          for (final (i, ok) in recent.indexed)
            {
              'elapsedSec': 40,
              'success': ok,
              'date': DateTime(2026, 12, i + 1).toIso8601String(),
            },
        ],
      };
      await tester.pumpWidget(
        AppSettingsScope(
          settings: AppSettings(),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: MissionHistoryScreen(
              key: ValueKey(count),
              repository: MissionRepository(
                dio: Dio()..httpClientAdapter = _FakeAdapter(body),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp(r'^\d+번째 도전, (성공|실패)$')),
        findsNWidgets(recent.length),
      );
      for (final (i, ok) in recent.indexed) {
        expect(
          find.bySemanticsLabel('${i + 1}번째 도전, ${ok ? "성공" : "실패"}'),
          findsOneWidget,
        );
      }
      expect(find.text('$count회'), findsWidgets);
      if (count == 1) {
        expect(find.text('한 번 더 성공하면 시간 변화를 확인할 수 있어요.'), findsOneWidget);
        expect(find.text('성공 시간 40초'), findsOneWidget);
      }
      if (count > 1) expect(find.text('같은 시간이 걸렸어요.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  test('시간 비교는 최근 열 건 안의 성공만 사용하고 실패 시간은 그래프에 보존한다', () {
    MissionAttempt attempt(int sec, bool success) => MissionAttempt(
      elapsedSec: sec,
      success: success,
      date: DateTime(2026, 12, 1),
    );
    final failed = attempt(3, false);
    final first = attempt(90, true);
    final none = RecentMissionTimes([first, ...List.filled(10, failed)]);
    expect(none.attempts, List.filled(10, failed));
    expect(none.measurements, isEmpty);
    expect(none.assessment, '미션을 완료하면 걸린 시간을 비교할 수 있어요.');

    final one = RecentMissionTimes([failed, first, failed]);
    expect(one.measurements, [('성공 시간', 90)]);
    expect(one.spoken, contains('성공 시간 1분 30초'));
    expect(one.assessment, '한 번 더 성공하면 시간 변화를 확인할 수 있어요.');

    for (final (sec, expected) in [
      (63, '이전보다 27초 짧게 걸렸어요.'),
      (105, '이전보다 15초 더 걸렸어요.'),
      (90, '같은 시간이 걸렸어요.'),
    ]) {
      final times = RecentMissionTimes([
        attempt(400, true),
        ...List.filled(6, failed),
        first,
        failed,
        attempt(sec, true),
        failed,
      ]);
      expect(times.measurements, [('첫 성공', 90), ('최근 성공', sec)]);
      expect(times.assessment, expected);
      expect(times.spoken, contains(expected));
      expect(times.attempts.length, 10);
      expect(times.attempts.last, failed);
    }
  });

  test('성공한 미션이 여러 업종이면 같은 업종끼리만 걸린 시간을 견준다', () {
    MissionAttempt attempt(int sec, bool success, BusinessType type) =>
        MissionAttempt(
          elapsedSec: sec,
          success: success,
          date: DateTime(2026, 12, 1),
          type: type,
        );
    // 카페는 10분, 공항은 1분 걸렸다. 금방 끝난 카페 실패(20초)는 견주지 않는다.
    final times = RecentMissionTimes([
      attempt(600, true, BusinessType.cafe),
      attempt(60, true, BusinessType.airport),
      attempt(20, false, BusinessType.cafe),
      attempt(480, true, BusinessType.cafe),
    ]);
    expect(times.mixed, isTrue);
    expect(times.measurements, isEmpty);
    expect(times.assessment, RecentMissionTimes.byTypeNote);
    expect(times.byType.map((g) => g.label), ['카페', '공항']);
    expect(times.byType.first.measurements, [('첫 성공', 600), ('최근 성공', 480)]);
    expect(times.byType.first.assessment, '이전보다 2분 짧게 걸렸어요.');
    expect(times.byType.last.measurements, [('성공 시간', 60)]);
    expect(times.byType.last.assessment, '한 번 더 성공하면 시간 변화를 확인할 수 있어요.');
    expect(times.spoken, contains('카페. 첫 성공 10분. 최근 성공 8분. 이전보다 2분 짧게 걸렸어요.'));
    expect(times.spoken, isNot(contains('9분')));

    // 성공이 한 업종뿐이면 예전처럼 하나로 견준다.
    final one = RecentMissionTimes([
      attempt(90, true, BusinessType.train),
      attempt(30, false, BusinessType.cafe),
      attempt(70, true, BusinessType.train),
    ]);
    expect(one.mixed, isFalse);
    expect(one.measurements, [('첫 성공', 90), ('최근 성공', 70)]);
    expect(one.assessment, '이전보다 20초 짧게 걸렸어요.');

    // 업종을 보내지 않는 예전 서버의 기록도 하나로 견준다.
    final old = MissionAttempt.fromJson(const {
      'elapsedSec': 40,
      'success': true,
      'date': '2026-12-01',
    });
    expect(old.type, isNull);
    expect(
      MissionAttempt.fromJson(const {
        'elapsedSec': 40,
        'success': true,
        'date': '2026-12-01',
        'businessType': 'airport',
      }).type,
      BusinessType.airport,
    );
  });

  testWidgets('전체와 여섯 업종은 상세 요청에 그대로 전달되고 뒤로 가면 기록 필터와 위치가 복원된다', (
      tester,
      ) async {
    voice = FakeVoiceService();
    AuthRepository.current = const Member(
      memberId: 1,
      loginId: 'review',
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
    String filter = '전체 업종';
    for (final type in <BusinessType?>[null, ...BusinessType.values]) {
      if (type != null) {
        await tap(tester, filter);
        await tap(tester, type.label);
        filter = type.label;
      }
      final open = find.text('자세한 통계 보기');
      await tester.ensureVisible(open);
      final scroll = Scrollable.of(tester.element(open)).position;
      final offset = scroll.pixels;
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.byType(MissionDetailStatsScreen), findsOneWidget);
      expect(
        tester.widget<RecordFilter>(find.byType(RecordFilter)).value,
        type,
      );
      expect(adapter.asked!.queryParameters, {
        'memberId': 1,
        if (type != null) 'businessType': type.name,
      });
      if (type == null) {
        await tap(tester, '단계별');
        expect(
          find.text('업종마다 단계가 달라요. 업종을 선택하면 단계별 통계를 볼 수 있어요.'),
          findsOneWidget,
        );
        await tap(tester, filter);
        await tap(tester, '카페');
        expect(find.text('단계별 평균 시간'), findsOneWidget);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester.widget<RecordFilter>(find.byType(RecordFilter)).value,
        type,
      );
      expect(scroll.pixels, offset);
    }
  });

  testWidgets('시간과 짧은 어절은 줄 안에서 함께 읽고 낭독에는 원문이 전달된다', (tester) async {
    const original = '최근 10번 도전은 어려워요. 실수는 없었어요. 1분 30초 걸리고 27초 남았어요.';
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 155,
            child: RecordText(original, style: TextStyle(fontSize: 18)),
          ),
        ),
      ),
    );
    final paragraph = tester.renderObject<RenderParagraph>(find.text(original));
    final display = paragraph.text.toPlainText(includeSemanticsLabels: false);
    expect(paragraph.text.toPlainText(), original);
    for (final raw in ['최근', '10번', '어려워요.', '없었어요.', '1분 30초', '걸리고', '27초']) {
      final token = raw
          .split(' ')
          .map((s) => s.split('').join('\u2060'))
          .join('\u00a0');
      final index = display.indexOf(token);
      expect(index, greaterThanOrEqualTo(0));
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: index, extentOffset: index + token.length),
      );
      expect(boxes, isNotEmpty);
      expect(boxes.map((b) => b.top).toSet(), hasLength(1), reason: raw);
    }
    const longReason = '결제수단확인단계에서선택하신옵션을다시확인해주세요';
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 110,
            child: RecordText(longReason, style: TextStyle(fontSize: 20)),
          ),
        ),
      ),
    );
    final longParagraph = tester.renderObject<RenderParagraph>(
      find.text(longReason),
    );
    final lines = longParagraph.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: longReason.length),
    );
    expect(lines.map((box) => box.top).toSet().length, greaterThan(1));
    expect(
      lines.every((box) => box.right <= longParagraph.size.width + 1),
      isTrue,
    );
    expect(longParagraph.text.toPlainText(), longReason);
  });
}