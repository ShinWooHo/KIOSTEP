import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/data/auth_repository.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_report.dart';
import 'package:kiostep_app/data/mission_report_pdf.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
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
    // 같은 업종의 성공한 미션끼리만 견준다(최근에 성공한 업종부터).
    // 맨 처음 기록인 실패한 카페(2분 30초)와 맨 끝 병원(55초)은 견주지 않는다.
    expect(r.timeChanges, [
      '카페 · 처음 1분 50초 → 최근 1분 · 50초 빨라졌어요',
      '기차 · 처음 2분 10초 → 최근 1분 35초 · 35초 빨라졌어요',
    ]);
    // 걸린 시간 변화는 업종별로 묶는다(최근에 한 업종부터, 묶음 안은 오래된 것부터).
    final groups = r.timeGroups;
    expect(groups.map((g) => g.place), ['병원', '카페', '기차', '패스트푸드']);
    final cafe = groups[1];
    expect((cafe.total, cafe.success), (3, 2));
    expect(cafe.records.first.title, '아이스 아메리카노 한 잔');
    expect(cafe.change, '처음 1분 50초 → 최근 1분 · 50초 빨라졌어요');
    // 성공이 한 번뿐인 업종은 견주지 않고 안내한다.
    expect(groups[3].canCompare, isFalse);
    expect(groups[3].change, '한 번 더 성공하면 시간 변화를 볼 수 있어요');
    // 실패한 미션에 붙이는 이름·매장과 실수한 단계.
    final failed = cafe.records.first;
    expect(MissionReport.nameOf(failed), '아이스 아메리카노 한 잔 · 메가MGC커피');
    expect(MissionReport.mistakeStepsOf(failed), ['메뉴', '옵션']);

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

  test('걸린 시간은 같은 업종의 성공한 미션끼리만 견준다', () {
    Map<String, dynamic> rec(String type, bool success, int sec, int day) =>
        _record(
          type: type,
          title: '미션',
          place: '연습 매장',
          success: success,
          sec: sec,
          mode: 'TOUCH',
          at: '2026-12-${day.toString().padLeft(2, '0')}T10:00:00',
        );
    MissionReport of(List<Map<String, dynamic>> list) => MissionReport.from(
      list.map(MissionRecord.fromJson).toList(),
      name: '김연습',
    );

    // 카페는 10분, 공항은 1분 걸렸다. 업종이 달라 견주지 않는다.
    // 금방 끝난 실패(20초)도 "빨라졌어요"라고 하지 않는다.
    final mixed = [
      rec('cafe', true, 600, 1),
      rec('airport', true, 60, 2),
      rec('cafe', false, 20, 3),
    ];
    expect(of(mixed).timeChanges, isEmpty);
    final cafe = of(mixed).timeGroups.firstWhere((g) => g.place == '카페');
    expect(cafe.change, '한 번 더 성공하면 시간 변화를 볼 수 있어요');
    // 실패만 있으면 성공하라고 안내한다.
    expect(
      of([rec('cinema', false, 30, 1)]).timeGroups.single.change,
      '성공하면 걸린 시간을 견줄 수 있어요',
    );

    // 카페를 한 번 더 성공하면 카페끼리만 견준다.
    final again = [...mixed, rec('cafe', true, 480, 4)];
    expect(of(again).timeChanges, ['카페 · 처음 10분 → 최근 8분 · 2분 빨라졌어요']);

    // 더 걸렸을 때와 같을 때.
    expect(
      of([rec('train', true, 60, 1), rec('train', true, 90, 2)]).timeChanges,
      ['기차 · 처음 1분 → 최근 1분 30초 · 30초 더 걸렸어요'],
    );
    expect(
      of([rec('train', true, 60, 1), rec('train', true, 60, 2)]).timeChanges,
      ['기차 · 처음 1분 → 최근 1분 · 걸린 시간이 같아요'],
    );

    // 이름이 없는 예전 기록은 업종 이름으로 적는다.
    final old = MissionRecord(
      missionId: 'old',
      success: true,
      elapsedSec: 30,
      createdAt: DateTime(2026, 11, 27),
      type: BusinessType.cafe,
    );
    expect(MissionReport.nameOf(old), '카페 미션');
  });

  test('한 번뿐이거나 실수가 없으면 그에 맞는 말을 한다', () {
    final r = MissionReport.from([
      MissionRecord.fromJson(_records.last),
    ], name: '김연습');
    expect(r.period, '12월 11일');
    expect(r.timeChanges, isEmpty);
    expect(r.mistakeSpots, isEmpty);
    expect(r.slowSteps, isEmpty);
    expect(r.headline, contains('아주 잘하고 있어요!'));
    expect(r.tips, ['버튼으로 하기로도 도전해 보세요. 화면을 눌러서 고르면 돼요.']);
  });

  test('날짜별 요약: 최근 날부터, 그날의 성공·실패·실수와 가장 힘들었던 곳', () {
    final days = report().days;
    expect(days.length, 8);
    expect(days.first.label, '12월 11일 (금)');
    final first = days.last; // 12월 1일: 카페 미션 실패, 메뉴 2번·옵션 1번 실수
    expect(first.label, '12월 1일 (화)');
    expect((first.total, first.success, first.fail), (1, 0, 1));
    expect(first.avgSec, 150);
    expect(first.mistakes, 3);
    expect(first.hardest!.label, '카페 · 메뉴');
    expect(first.hardest!.mistakes, 2);
    // 실수가 없던 날은 가장 오래 머문 단계가 나온다.
    final clean = days.firstWhere((d) => d.label == '12월 7일 (월)');
    expect(clean.mistakes, 0);
    expect(clean.hardest!.label, '패스트푸드 · 메뉴');
    expect(clean.hardest!.mistakes, 0);
  });

  test('같은 날 한 미션은 하루로 묶고 시간 순서로 놓는다', () {
    MissionRecord at(int day, int hour, {bool success = true}) => MissionRecord(
      missionId: 'm$day-$hour',
      success: success,
      elapsedSec: 60,
      createdAt: DateTime(2026, 12, day, hour),
      type: BusinessType.train,
      inputMode: InputMode.voice,
      steps: const [
        MissionRecordStep(
          name: '도착역',
          durationMs: 9000,
          mistakes: 1,
          voiceTry: 3,
          voiceOk: 2,
        ),
      ],
    );
    final r = MissionReport.from([
      at(7, 15),
      at(8, 9),
      at(7, 10, success: false),
    ], name: '김연습');
    expect(r.days.map((d) => d.label), ['12월 8일 (화)', '12월 7일 (월)']);
    final seventh = r.days.last;
    expect(seventh.records.map((x) => x.createdAt.hour), [10, 15]);
    expect((seventh.total, seventh.success, seventh.fail), (2, 1, 1));
    expect(seventh.mistakes, 2);
    expect((r.voiceTry, r.voiceOk), (9, 6));
  });

  test('업종별 합계와 단계별 기록 전체', () {
    final r = report();
    final cafe = r.places.first; // 미션을 가장 많이 한 업종
    expect(cafe.place, '카페');
    expect((cafe.total, cafe.success, cafe.successRate), (3, 2, 67));
    expect(cafe.avgSec, 107); // (150+110+60) / 3
    expect(cafe.mistakes, 4);
    expect(r.places.fold(0, (s, p) => s + p.total), r.total);
    // 단계별 기록은 실수가 많은 것부터이고, 실수가 없는 단계도 모두 들어 있다.
    expect(r.spots.first.label, '카페 · 메뉴');
    expect(r.spots.take(4).toList(), r.mistakeSpots);
    expect(r.spots.fold(0, (s, x) => s + x.mistakes), r.mistakes);
    expect(r.spots.any((x) => x.mistakes == 0), isTrue);
  });

  group('PDF 보고서', () {
    ByteData font(String path) =>
        ByteData.sublistView(File(path).readAsBytesSync());

    Future<Uint8List> build(MissionReport r) => buildMissionReportPdf(
      r,
      regular: font(reportFontRegular),
      bold: font(reportFontBold),
      now: DateTime(2026, 12, 11),
    );

    /// PDF 안에 적힌 쪽 수(/Type /Pages 의 /Count).
    int pageCount(Uint8List pdf) => int.parse(
      RegExp(r'/Type\s*/Pages[^>]*?/Count\s+(\d+)')
          .firstMatch(latin1.decode(pdf))!
          .group(1)!,
    );

    test('기록으로 PDF 문서를 만든다', () async {
      final pdf = await build(report());
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
      expect(latin1.decode(pdf.sublist(pdf.length - 8)), contains('%%EOF'));
      expect(pageCount(pdf), greaterThanOrEqualTo(3));
      // 글꼴은 쓴 글자만 넣으므로 파일이 작다(글꼴 파일 둘은 5MB쯤).
      expect(pdf.length, lessThan(400 * 1024));
    });

    test('단계 기록이 없거나 글꼴에 없는 글자가 있어도 만든다', () async {
      final r = MissionReport.from([
        MissionRecord(
          missionId: 'old',
          success: false,
          elapsedSec: 40,
          createdAt: DateTime(2026, 12, 1, 9),
          title: '🎉 漢字 Café 미션',
          failReason: '',
        ),
      ], name: '김연습');
      final pdf = await build(r);
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
      expect(pageCount(pdf), greaterThanOrEqualTo(1));
    });

    test('기록이 아주 많아도 만들고, 미션별 기록은 최근 것만 적는다', () async {
      final many = [
        for (var i = 0; i < 300; i++)
          MissionRecord(
            missionId: 'm$i',
            success: i.isEven,
            elapsedSec: 60 + i % 40,
            createdAt: DateTime(2026, 1, 1, 9).add(Duration(hours: 7 * i)),
            type: BusinessType.values[i % BusinessType.values.length],
            title: '미션 $i',
            goal: '내일 서울에서 대전 가는 기차표를 어른 1명으로 사세요.',
            inputMode: InputMode.values[i % 2],
            failReason: i.isEven ? null : '경로 2명 표여야 해요. (지금 어른 2명)',
            steps: const [
              MissionRecordStep(name: '메뉴', durationMs: 20000, mistakes: 1),
              MissionRecordStep(name: '결제', durationMs: 9000),
            ],
          ),
      ];
      final few = await build(
        MissionReport.from(many.take(100).toList(), name: '김연습'),
      );
      final all = await build(MissionReport.from(many, name: '김연습'));
      // 300건이어도 미션별 기록은 100건만 적으므로, 쪽 수는 요약 표가 길어진 만큼만 는다.
      expect(pageCount(all), lessThan(pageCount(few) + 8));
    });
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

  testWidgets('통계 보내기: 요약을 미리 보여 주고, 보내기를 누르면 PDF 문서를 넘긴다', (tester) async {
    Uint8List? sent;
    String? sentName;
    String? sentText;
    await open(
      tester,
      MissionReportScreen(
        repository: repo(),
        sharer: (pdf, fileName, text) async {
          sent = pdf;
          sentName = fileName;
          sentText = text;
        },
      ),
    );

    // PDF에 무엇이 담기는지 알려 준다.
    for (final line in [
      'PDF 문서에 담기는 내용',
      '1. 날짜별 요약 (연습한 날 8일)',
      '5. 날짜별 미션 기록 (미션 8번)',
    ]) {
      expect(
        find.byWidgetPredicate((w) => w is RecordText && w.text == line),
        findsOneWidget,
      );
    }

    // 요약 1
    expect(find.text('김연습 님의 연습 결과'), findsOneWidget);
    expect(
      find.text('12월 1일 ~ 12월 11일 기록', skipOffstage: false),
      findsNWidgets(3),
    );
    expect(find.textContaining('성공률 75%', findRichText: true), findsOneWidget);
    expect(find.text('실수가 많았던 곳'), findsOneWidget);
    expect(find.text('카페 · 메뉴'), findsNWidgets(2)); // 실수, 오래 걸린 단계
    expect(find.text('3번'), findsOneWidget);
    // 요약 2: 업종별 걸린 시간. 실패한 미션은 실수한 단계와 까닭이 붙는다.
    expect(
      find.text('처음 1분 50초 → 최근 1분 · 50초 빨라졌어요', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text('아이스 아메리카노 한 잔 · 메가MGC커피', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '메뉴 · 옵션 단계  아이스로 골라야 해요.',
        findRichText: true,
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(find.text('다음 연습 추천', skipOffstage: false), findsOneWidget);
    // 요약 3: 미션별 기록
    expect(find.text('미션별 기록', skipOffstage: false), findsOneWidget);
    expect(find.text('내과 접수', skipOffstage: false), findsOneWidget);
    expect(find.text('빅맥 세트', skipOffstage: false), findsOneWidget);
    expect(find.text('외 4개 미션', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 글꼴을 읽고 PDF를 만드는 일은 진짜 시간이 걸려서 runAsync 안에서 누른다.
    await tester.runAsync(() async {
      await tester.tap(find.text('카카오톡으로 보내기'));
      for (var i = 0; i < 400 && sent == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await tester.pumpAndSettle();

    expect(sent, isNotNull);
    expect(String.fromCharCodes(sent!.take(5)), '%PDF-');
    expect(sent!.length, greaterThan(10 * 1024));
    expect(sentName, matches(RegExp(r'^kiostep_report_\d{8}\.pdf$')));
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
