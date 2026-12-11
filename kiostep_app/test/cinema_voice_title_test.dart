import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/screens/cinema/cinema_kiosk.dart';
import 'package:kiostep_app/screens/cinema/cinema_voice_title.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

const _titles = ['폭설', '유 캔 씨 에브리씽', '헥스: 마녀왕국'];

class _Voice extends FakeVoiceService {
  @override
  Future<String?> listen({void Function(String)? onPartial}) async =>
      'You can see 에브리싱 볼게요';
}

class _Movies extends MissionRepository {
  @override
  Future<(List<Movie>, List<String>)> fetchMovies() async => (
    [for (var i = 0; i < _titles.length; i++) Movie(i + 1, _titles[i])],
    builtinShowTimes,
  );
}

void main() {
  test('영화 제목의 한국어·영어·혼합 인식 결과를 같은 상영작에 연결한다', () {
    for (final transcript in [
      '유 캔 씨 에브리씽',
      '유켄시 에브리띵 예매할게요',
      'You can see everything',
      'YOU CAN C 에브리싱 볼래요',
      '유 can see every thing',
      '에브리씽이요',
    ]) {
      expect(matchCinemaMovieTitle(transcript, _titles), 1, reason: transcript);
    }
    expect(matchCinemaMovieTitle('헥스 마녀 왕국', _titles), 2);
    expect(matchCinemaMovieTitle('다른 영화 볼래요', _titles), -1);
  });

  test('긴 제목을 우선하고 공통 부제나 똑같이 발음되는 후보는 구별한다', () {
    const titles = ['마녀왕국', '헥스: 마녀왕국', '마녀왕국의 역습'];
    expect(matchCinemaMovieTitle('헥스 마녀왕국', titles), 1);
    expect(matchCinemaMovieTitle('마녀왕국이요', titles.sublist(1)), -1);
    expect(
      matchCinemaMovieTitle('You can see everything', [
        '유 캔 씨 에브리씽',
        '유 켄 시 에브리싱',
      ]),
      -1,
    );
  });

  testWidgets('영화관에서 인식한 혼합 표기 제목으로 상영시간 선택 화면이 열린다', (tester) async {
    final previous = voice;
    voice = _Voice();
    addTearDown(() => voice = previous);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          home: CinemaKiosk(
            repository: _Movies(),
            now: () => DateTime.utc(2026, 12, 7, 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('말로 하기'));
    await tester.pumpAndSettle();
    expect(find.text('10:20'), findsOneWidget);
    expect(find.textContaining(_titles[1]), findsWidgets);
  });
}
