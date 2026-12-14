import 'dart:math';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/kiosk_layout_picker.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/data/hospital_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/cinema/cinema_kiosk.dart';
import 'package:kiostep_app/screens/common/mode_select_screen.dart';
import 'package:kiostep_app/screens/hospital/hospital_home_screen.dart';
import 'package:kiostep_app/screens/hospital/hospital_identify_screen.dart';
import 'package:material_ui/material_ui.dart';

final _day = DateTime.utc(2026, 12, 7);
DateTime _morning() => _day.add(const Duration(hours: 1)); // 한국 시각 10시

class _Movies extends MissionRepository {
  _Movies({this.fixtures});

  final List<Movie>? fixtures;

  @override
  Future<(List<Movie>, List<String>)> fetchMovies() async => (
    fixtures ??
        [
          const Movie(1, '국제시장', hall: 2).withPracticeTimes(_day, ['11:00']),
          const Movie(
            7,
            '명량',
            hall: 4,
            runtimeMinutes: 100,
            runtimeEstimated: false,
          ).withPracticeTimes(_day, ['12:50', '18:20']),
        ],
    <String>[],
  );
}

Future<void> _open(WidgetTester tester, Widget home) async {
  voice = FakeVoiceService();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 915);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    AppSettingsScope(
      settings: AppSettings(),
      child: MaterialApp(theme: AppTheme.light(), home: home),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  expect(target, findsOneWidget);
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder _cardFor(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first;

/// 줄 번호와 관계없이 각 버튼 안에서 글이 시작되는 위치를 비교한다.
void _expectAlignedCards(
  WidgetTester tester,
  List<String> labels, {
  required Finder Function(String label) detail,
}) {
  final buttons = labels.map(_cardFor).toList();
  final boxes = buttons.map(tester.getRect).toList();
  for (final box in boxes.skip(1)) {
    expect(box.width, closeTo(boxes.first.width, 1), reason: '버튼 너비 $labels');
    expect(box.height, closeTo(boxes.first.height, 1), reason: '버튼 높이 $labels');
  }
  for (final findContent in [find.text, detail]) {
    final content = [
      for (var i = 0; i < labels.length; i++)
        tester
            .getRect(
              find.descendant(of: buttons[i], matching: findContent(labels[i])),
            )
            .shift(-boxes[i].topLeft),
    ];
    final leftAligned = content.every(
      (rect) => (rect.left - content.first.left).abs() <= 1,
    );
    final centered = content.every(
      (rect) => (rect.center.dx - content.first.center.dx).abs() <= 1,
    );
    expect(leftAligned || centered, isTrue, reason: '글의 가로 기준선 $labels');
    for (final rect in content.skip(1)) {
      expect(
        rect.top,
        closeTo(content.first.top, 1),
        reason: '글의 세로 기준선 $labels',
      );
    }
  }
}

void _expectAlignedHospitalTasks(WidgetTester tester) => _expectAlignedCards(
  tester,
  ['예약 확인', '진료 접수', '진료비 수납', '서류 발급'],
  detail: (title) => find.byWidgetPredicate(
    (widget) => widget is Text && widget.data != null && widget.data != title,
  ),
);

void main() {
  test('새 연습은 직전과 다른 형식을 뽑으며 모든 형식을 사용할 수 있다', () {
    final picker = KioskLayoutPicker(HospitalLayout.values, random: Random(7));
    final seen = <HospitalLayout>{};
    HospitalLayout? last;
    for (var i = 0; i < 50; i++) {
      final next = picker.next();
      expect(next, isNot(last));
      seen.add(next);
      last = next;
    }
    expect(seen, HospitalLayout.values.toSet());
  });

  for (final layout in HospitalLayout.values) {
    for (final width in [320.0, 412.0]) {
      testWidgets('병원 ${layout.name} 폭 $width에서 글씨 140%로 네 업무명이 한 줄씩 보인다', (
        tester,
      ) async {
        voice = FakeVoiceService();
        await tester.binding.setSurfaceSize(Size(width, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final settings = AppSettings()..setTextScale(1.4);
        await tester.pumpWidget(KioStepApp(settings: settings));
        Navigator.of(tester.element(find.text('시작하기'))).push(
          MaterialPageRoute<void>(
            builder: (_) => HospitalHomeScreen(layout: layout),
          ),
        );
        await tester.pumpAndSettle();
        for (final label in ['예약 확인', '진료 접수', '진료비 수납', '서류 발급']) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(label),
          );
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: label.length),
          );
          expect(
            boxes.map((box) => box.top).toSet(),
            hasLength(1),
            reason: label,
          );
          final lastGlyph = paragraph.getBoxesForSelection(
            TextSelection(
              baseOffset: label.length - 1,
              extentOffset: label.length,
            ),
          );
          expect(lastGlyph, isNotEmpty, reason: '$label 마지막 글자');
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('병원 ${layout.name} 배치에서 네 업무가 각각 올바른 환자 확인으로 이어진다', (
      tester,
    ) async {
      await _open(tester, HospitalHomeScreen(layout: layout));
      _expectAlignedHospitalTasks(tester);
      final reservation = tester.getCenter(find.text('예약 확인'));
      final walkIn = tester.getCenter(find.text('진료 접수'));
      switch (layout) {
        case HospitalLayout.tiles:
          expect(reservation.dx, lessThan(walkIn.dx));
          expect(reservation.dy, closeTo(walkIn.dy, 1));
        case HospitalLayout.grouped:
          expect(reservation.dy, lessThan(walkIn.dy));
          expect(
            tester.getBottomLeft(find.text('진료 전')).dy,
            lessThan(reservation.dy),
          );
        case HospitalLayout.desks:
          expect(
            tester.getTopRight(find.text('진료 전')).dx,
            lessThan(reservation.dx),
          );
      }
      tester.view.physicalSize = const Size(320, 680);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      await tester.pumpAndSettle();
      _expectAlignedHospitalTasks(tester);
      for (final (label, service, reserved) in [
        ('예약 확인', HospitalService.reception, true),
        ('진료 접수', HospitalService.reception, false),
        ('진료비 수납', HospitalService.payment, false),
        ('서류 발급', HospitalService.certificate, false),
      ]) {
        await _tap(tester, find.text(label));
        final visit = tester
            .widget<HospitalIdentifyScreen>(find.byType(HospitalIdentifyScreen))
            .visit;
        expect(
          (visit.service, visit.hasReservation, visit.layout),
          (service, reserved, layout),
        );
        await _back(tester);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final layout in CinemaLayout.values) {
    for (final (width, scale) in [(412.0, 1.0), (700.0, 1.4)]) {
      testWidgets('영화관 ${layout.name} 폭 $width에서 영화와 회차별 카드 크기와 글이 정렬된다', (
        tester,
      ) async {
        final movies = [
          const Movie(
            1,
            '명량',
            hall: 1,
          ).withPracticeTimes(_day, ['09:10', '11:40']),
          const Movie(
            2,
            '그 해 여름, 우리가 함께 걸었던 아주 긴 여행',
            hall: 2,
            audience: 720000,
          ).withPracticeTimes(_day, ['11:40']),
          const Movie(3, '극한직업', hall: 3).withPracticeTimes(_day, ['11:40']),
        ];
        final titles = movies.map((movie) => movie.title).toList();
        await _open(
          tester,
          CinemaKiosk(
            layout: layout,
            repository: _Movies(fixtures: movies),
            now: _morning,
          ),
        );
        tester.view.physicalSize = Size(width, 915);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpAndSettle();
        _expectAlignedCards(
          tester,
          titles,
          detail: (_) => find.textContaining('분'),
        );
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(titles[1]))),
          findsAtLeastNWidgets(1),
        );
        if (layout == CinemaLayout.posterWall && width == 412) {
          final cards = titles
              .map((title) => tester.getRect(_cardFor(title)))
              .toList();
          expect(cards[0].top, closeTo(cards[1].top, 1));
          expect(cards[2].top, greaterThan(cards[0].bottom));
          expect(
            cards[2].center.dx,
            closeTo((cards[0].left + cards[1].right) / 2, 1),
          );
        }
        await _tap(tester, find.text(titles.first));
        _expectAlignedCards(tester, [
          '09:10',
          '11:40',
        ], detail: (_) => find.textContaining('종료'));
        expect(find.text('예매 마감'), findsOneWidget);
        expect(find.textContaining('잔여'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }

    testWidgets('영화관 ${layout.name} 배치에서 선택한 영화·회차·좌석이 일치한다', (tester) async {
      await _open(
        tester,
        CinemaKiosk(layout: layout, repository: _Movies(), now: _morning),
      );
      final first = tester.getCenter(find.text('국제시장'));
      final second = tester.getCenter(find.text('명량'));
      switch (layout) {
        case CinemaLayout.posterWall:
          expect(first.dx, lessThan(second.dx));
          expect(first.dy, closeTo(second.dy, 1));
        case CinemaLayout.filmList:
          expect(first.dy, lessThan(second.dy));
        case CinemaLayout.hallBoard:
          expect(find.text('2관'), findsOneWidget);
          expect(find.text('4관'), findsOneWidget);
      }
      await _tap(tester, find.text('명량'));
      expect(find.textContaining('4관 · 2D · 100분'), findsOneWidget);
      expect(find.text('11:00'), findsNothing);
      final afternoon = tester.getCenter(find.text('12:50'));
      final evening = tester.getCenter(find.text('18:20'));
      switch (layout) {
        case CinemaLayout.posterWall:
          expect(afternoon.dx, lessThan(evening.dx));
          expect(afternoon.dy, closeTo(evening.dy, 1));
        case CinemaLayout.filmList:
          expect(afternoon.dy, lessThan(evening.dy));
          expect(afternoon.dx, closeTo(evening.dx, 1));
        case CinemaLayout.hallBoard:
          final afternoonHeading = tester.getCenter(find.text('오후'));
          final eveningHeading = tester.getCenter(find.text('저녁'));
          expect(afternoonHeading.dy, lessThan(afternoon.dy));
          expect(afternoon.dy, lessThan(eveningHeading.dy));
          expect(eveningHeading.dy, lessThan(evening.dy));
      }
      await _back(tester);
      expect(find.byKey(ValueKey(layout)), findsOneWidget);

      tester.view.physicalSize = const Size(320, 680);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      await tester.pumpAndSettle();
      await _tap(tester, find.text('명량'));
      await _tap(tester, find.text('12:50'));
      await _tap(tester, find.text('일반 1명 · 자리 고르기'));
      final seat = find.bySemanticsLabel(RegExp(r'^[A-F][1-8] 자리$')).first;
      final seatName = tester.getSemantics(seat).label.split(' ').first;
      await _tap(tester, seat);
      await _tap(tester, find.text('1석 · 좌석선택'));
      expect(find.text('예매 내역 확인'), findsOneWidget);
      expect(find.text('명량'), findsOneWidget);
      expect(find.textContaining('12:50 ~ 14:30'), findsOneWidget);
      expect(find.text(seatName), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('실제 병원·영화관 연습 경로로 재입장하면 직전 형식을 반복하지 않는다', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    voice = FakeVoiceService();
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          navigatorKey: navigator,
          theme: AppTheme.light(),
          home: const SizedBox(),
        ),
      ),
    );
    for (final type in [BusinessType.hospital, BusinessType.cinema]) {
      Object? previous;
      for (var entry = 0; entry < 3; entry++) {
        navigator.currentState!.push(
          practiceModeRoute(type, PracticeMode.practice),
        );
        await tester.pumpAndSettle();
        final Object layout;
        if (type == BusinessType.hospital) {
          await _tap(tester, find.text('예약 확인'));
          layout = tester
              .widget<HospitalIdentifyScreen>(
                find.byType(HospitalIdentifyScreen),
              )
              .visit
              .layout;
          await _back(tester);
        } else {
          layout = CinemaLayout.values.singleWhere(
            (v) => find.byKey(ValueKey(v)).evaluate().isNotEmpty,
          );
        }
        expect(layout, isNot(previous));
        previous = layout;
        await _back(tester);
      }
    }
    expect(tester.takeException(), isNull);
  });
}
