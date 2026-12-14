import 'package:flutter_test/flutter_test.dart';
import 'package:kiostep_app/core/app_settings.dart';
import 'package:kiostep_app/core/app_theme.dart';
import 'package:kiostep_app/core/voice_service.dart';
import 'package:kiostep_app/data/extra_missions.dart';
import 'package:kiostep_app/data/mission_models.dart';
import 'package:kiostep_app/data/mission_repository.dart';
import 'package:kiostep_app/data/models.dart';
import 'package:kiostep_app/screens/cinema/cinema_kiosk.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Size;

const _movieTitle = '유 캔 씨 에브리씽';
const _showDate = '2099-03-12';
const _show = CinemaScreening(
  time: '14:00',
  endTime: '15:40',
  available: true,
  priceType: '일반',
  adultPrice: 12000,
  teenPrice: 9000,
  seniorPrice: 7000,
);

class _Showtimes extends MissionRepository {
  @override
  Future<(List<Movie>, List<String>)> fetchMovies() async => (
    const [
      Movie(1, '다른 영화', hall: 1, showDate: _showDate, screenings: [_show]),
      Movie(2, _movieTitle, hall: 4, showDate: _showDate, screenings: [_show]),
    ],
    const ['14:00'],
  );
}

class _Microphone extends FakeVoiceService {
  late String transcript;

  @override
  Future<String?> listen({void Function(String)? onPartial}) async =>
      transcript;
}

void main() {
  Future<void> bookByVoice(
    WidgetTester tester,
    List<String> seats,
    String seatUtterance,
    String methodLabel,
    List<String> paymentWords,
  ) async {
    final microphone = _Microphone();
    final originalVoice = voice;
    voice = microphone;
    addTearDown(() {
      voice = originalVoice;
      endMission();
    });
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final mission = generatedExtraMissionFromJson(BusinessType.cinema, {
      'id': 'ai-cinema-voice-seats',
      'title': '세 명 예매',
      'goal': '일반 3명, ${seats.join(', ')} 좌석으로 예매하세요.',
      'level': 'hard',
      'extra': {
        'spec': {
          'movie': _movieTitle,
          'time': '14:00',
          'showDate': _showDate,
          'hall': 4,
          'totalPrice': 36000,
          'adults': 3,
          'seats': seats,
        },
      },
    });
    expect(mission.cinemaGoal!.seats, seats);
    startMission(mission);
    await tester.pumpWidget(
      AppSettingsScope(
        settings: AppSettings(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: CinemaKiosk(
            repository: _Showtimes(),
            now: () => DateTime.utc(2099, 3, 12, 1), // 한국 10:00
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> say(String words) async {
      microphone.transcript = words;
      await tester.tap(find.byTooltip('말로 하기'));
      await tester.pumpAndSettle();
    }

    await say('유 캔 시 에브리싱');
    expect(find.text('상영시간표'), findsOneWidget);
    await say('오후 2시');
    await say('일반 세 명');
    await say('다음');
    await say(seatUtterance);
    expect(find.text('3석 · 좌석선택'), findsOneWidget);
    expect(find.text(seats.join('  ·  ')), findsOneWidget);
    await say('좌석 선택');
    expect(find.text('예매 내역 확인'), findsOneWidget);
    expect(find.text(seats.join(', ')), findsOneWidget);
    await say('결제 수단 선택');
    for (final label in ['카드 결제', '휴대폰 결제', 'QR 간편결제', '영화관람권']) {
      expect(find.text(label), findsOneWidget);
    }
    for (final words in paymentWords) {
      await say(words);
    }
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('입장권 (연습)'), findsOneWidget);
    expect(find.text('미션 성공!'), findsOneWidget);
    final receiptLabel = methodLabel == '영화관람권'
        ? '영화관람권 사용 완료'
        : '$methodLabel 완료';
    expect(find.text(receiptLabel), findsOneWidget);
    expect(find.text('36,000원'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  testWidgets(
    '영화 이름의 발음 차이와 붙여 말한 세 좌석을 알아듣고 미션 입장권을 발급한다',
    (tester) => bookByVoice(
      tester,
      ['C1', 'C2', 'C3'],
      'c1c2c3',
      '카드 결제',
      ['체크카드', '카드 꽂기', '카드 뽑기'],
    ),
  );
  testWidgets(
    'AE로 받아쓴 A2를 미션 좌석으로 예매한다',
    (tester) => bookByVoice(
      tester,
      ['A1', 'A2', 'A3'],
      'A1, AE, A3',
      '휴대폰 결제',
      ['애플 페이로 할게요', '휴대폰 대기'],
    ),
  );
  testWidgets(
    '22로 받아쓴 E2를 미션 좌석으로 예매한다',
    (tester) => bookByVoice(
      tester,
      ['E1', 'E2', 'E3'],
      '21, 22, 23',
      'QR 간편결제',
      ['휴대폰으로 큐알 결제', '스캔'],
    ),
  );
  testWidgets(
    '26으로 받아쓴 E6를 미션 좌석으로 예매한다',
    (tester) => bookByVoice(
      tester,
      ['E5', 'E6', 'E7'],
      'E5, 26, E7',
      '영화관람권',
      ['관람권', '번호 사팔이육', '관람권 사용'],
    ),
  );
}
