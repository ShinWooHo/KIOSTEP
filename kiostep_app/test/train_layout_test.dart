import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/train_kiosk_layout.dart';
import 'package:kiostep_app/main.dart';
import 'package:kiostep_app/screens/train/train_kiosk.dart' show dateText;
import 'package:material_ui/material_ui.dart' show Draggable;

/// 기차 발매기 화면 구성: 연습마다 바뀌고, 어느 구성이든 끝까지 표를 살 수 있다.
void main() {
  Future<void> tap(WidgetTester tester, String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  tearDown(() => TrainKioskLayout.pinned = null);

  test('바로 전 연습과 같은 배치는 나오지 않고, 모든 배치가 나올 수 있다', () {
    final seen = <String>{};
    TrainKioskLayout? last;
    for (var i = 0; i < 300; i++) {
      final l = TrainKioskLayout.next();
      if (last != null) expect(l.sameArrangement(last), isFalse);
      seen.add('${l.stationNav}/${l.stationStyle}/${l.trainStyle}');
      last = l;
    }
    expect(seen.length, 8);
    expect(TrainKioskLayout.all.length, 16);
  });

  const phones = {
    '큰 휴대폰': Size(1080, 2400),
    '작은 휴대폰': Size(768, 1664),
  };

  for (final layout in TrainKioskLayout.all) {
    for (final phone in phones.entries) {
      testWidgets('${phone.key}: $layout 에서 미션대로 표를 살 수 있다',
          (tester) async {
        voice = FakeVoiceService();
        tester.view.physicalSize = phone.value;
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);
        addTearDown(endMission);
        TrainKioskLayout.pinned = layout;
        await tester.pumpWidget(KioStepApp(settings: AppSettings()));

        await tap(tester, '시작하기');
        await tap(tester, '로그인 없이 둘러보기');
        await tap(tester, '기차');
        await tap(tester, '미션하기');
        await tap(tester, '서울에서 대전까지');
        await tap(tester, '버튼으로 하기');
        await tap(tester, '승차권 사기');

        // 도착역: 찾기 단추 자리와 역 단추 모양이 구성대로 나온다.
        final side = layout.stationNav == StationNav.side;
        expect(find.text('가나다 찾기'), side ? findsOneWidget : findsNothing);
        expect(find.text('가나다로 찾기'), side ? findsNothing : findsOneWidget);
        if (side) {
          // 왼쪽 ㄱ~ㅎ 단추는 늘 보이고, 누르면 그 글자의 역만 나온다.
          await tap(tester, 'ㄷ');
        }

        // 고른 내용 줄은 구성대로 위 또는 아래에 있다.
        final summaryTop = tester.getRect(find.text('처음으로')).top;
        final stationTop = tester.getRect(find.text('대전').first).top;
        expect(summaryTop > stationTop, layout.summaryBottom);

        await tap(tester, '대전');
        await tap(tester, '대전역으로 · 확인');

        final now = DateTime.now();
        final tomorrow = DateTime(now.year, now.month, now.day + 1);
        await tap(tester, '내일');
        await tap(tester, '${dateText(tomorrow)} · 확인');
        await tap(tester, '빠른 열차');
        await tap(tester, '빠른 열차 · 확인');
        await tap(tester, '모두 1명 · 확인');

        // 열차: 시간표 모양이면 머리줄이 있다.
        final table = layout.trainStyle == TrainDisplay.table;
        expect(find.text('출발'), table ? findsOneWidget : findsNothing);
        await tap(tester, '일반실');
        await tap(tester, 'KTX 101 · 일반실 · 확인');

        await tap(tester, '카드');
        final card = tester.getCenter(find.byType(Draggable<String>));
        final slot = tester.getCenter(find.text('카드 넣는 곳'));
        await tester.timedDragFrom(
            card, slot - card, const Duration(milliseconds: 600));
        await tester.pumpAndSettle();
        await tap(tester, '카드 뺐어요 · 승차권 받기');

        expect(find.text('🎉 미션 성공!'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
