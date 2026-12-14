import 'dart:math';

import 'cinema_seat_inventory.dart';
import 'extra_missions.dart';
import 'mission_models.dart';
import 'models.dart';

const cinemaSoloPreset = 'cinema-preset-solo';
const cinemaCouplePreset = 'cinema-preset-couple';
const cinemaFamilyPreset = 'cinema-preset-family';

/// 기본 미션을 예매 화면과 같은 상영표로 만든다.
List<Mission> cinemaPresetMissions(List<Movie> movies, DateTime now) {
  final cutoff = now.add(const Duration(minutes: 5));
  final choices = [
    for (final movie in movies)
      if (movie.showDate != null &&
          movie.hall != null &&
          (!movie.fromPublicData || movie.posterUrl != null))
        for (final show in movie.screenings)
          if (movie.canBook(show, cutoff)) (movie, show),
  ];
  if (choices.isEmpty) return [];
  final first = choices.first;
  final second =
      choices.where((c) => c.$1.title != first.$1.title).firstOrNull ??
      choices.skip(1).firstOrNull ??
      first;

  final third =
      choices
          .where(
            (c) =>
                c.$1.title != first.$1.title && c.$1.title != second.$1.title,
          )
          .firstOrNull ??
      choices.where((c) => c != first && c != second).firstOrNull ??
      first;
  final random = Random();

  Mission make((Movie, CinemaScreening) choice, MissionLevel level) {
    final (movie, show) = choice;
    final (id, title, adults, teens, seniors, limit) = switch (level) {
      MissionLevel.easy => (
        cinemaSoloPreset,
        "'${movie.title}' 예매",
        1,
        0,
        0,
        null,
      ),
      MissionLevel.normal => (cinemaCouplePreset, '부부 영화 나들이', 0, 0, 2, 240),
      MissionLevel.hard => (cinemaFamilyPreset, '세 명이 나란히 영화 보기', 1, 2, 0, 300),
    };
    // 마지막 결제 화면에서 무엇으로 낼지. 영화관 미션은 카드 결제나 휴대폰 결제 중 하나를 정한다.
    final pay = switch (level) {
      MissionLevel.easy => PayMethod.card,
      MissionLevel.normal => PayMethod.phone,
      MissionLevel.hard => PayMethod.card,
    };
    final seats = CinemaSeatInventory.adjacentSeats(
      adults + teens + seniors,
      random,
    );
    final goal = CinemaGoal(
      movie: movie.title,
      time: show.time,
      showDate: movie.showDate,
      hall: movie.hall,
      adults: adults,
      teens: teens,
      seniors: seniors,
      seats: seats,
      totalPrice: show.total(adults, teens, seniors),
      pay: pay,
    );
    final time = showTimeText(show.time);
    return Mission(
      id: id,
      type: BusinessType.cinema,
      level: level,
      title: title,
      goal:
          "'${movie.title}' $time 상영을 ${goal.peopleText}으로 예매하세요. 지정 좌석은 ${seats.join(', ')}입니다. ${pay.missionSentence}",
      steps: [
        "'${movie.title}' 보기",
        '$time 상영',
        goal.peopleText,
        '${seats.join(', ')} 좌석 고르기',
        pay.missionStep,
      ],
      hints: [
        seniors > 0
            ? '인원 화면에서 일반은 0명으로 줄이고 경로를 2명으로 올리세요.'
            : '영화를 고른 뒤 상영 시각을 누르세요.',
        pay.missionHint,
      ],
      timeLimitSec: limit,
      cinemaGoal: goal,
    );
  }

  return [
    make(first, MissionLevel.easy),
    make(second, MissionLevel.normal),
    make(third, MissionLevel.hard),
  ];
}
