package com.example.kiostep.cinema;

import com.example.kiostep.cinema.CinemaService.Movie;
import com.fasterxml.jackson.annotation.JsonIgnore;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.stream.IntStream;

/** 한국 시각 기준의 연습용 일반 2D 시간표. 화면과 미션이 동일한 회차·요금을 사용한다. */
public record CinemaSchedule(List<Film> movies, List<String> times) {
    private static final int CLEANING_MINUTES = 20;
    private static final int DEFAULT_RUNTIME = 120;
    private static final int MISSION_MINUTES = 5;

    public record Film(int rank, String title, String openDate, long audience, String source,
                       String posterUrl, int runtimeMinutes, boolean runtimeEstimated,
                       int hall, String showDate, List<Screening> screenings) {}

    public record Screening(String time, String endTime, boolean available, String priceType,
                            int adultPrice, int teenPrice, int seniorPrice,
                            @JsonIgnore boolean missionEligible) {
        public int total(int adults, int teens, int seniors) {
            return adultPrice * adults + teenPrice * teens + seniorPrice * seniors;
        }
    }

    public record Choice(Film film, Screening screening) {}

    public List<Choice> missionChoices() {
        return movies.stream().flatMap(film -> film.screenings().stream()
                .filter(Screening::missionEligible)
                .map(screening -> new Choice(film, screening))).toList();
    }

    static CinemaSchedule create(List<Movie> movies, LocalDateTime now) {
        LocalDate day = now.toLocalDate();
        List<Film> films = plan(movies, day, now);
        // 마지막 회차까지 미션을 마칠 시간이 부족하면 전체 시간표를 다음 날로 넘긴다.
        if (films.stream().flatMap(film -> film.screenings().stream()).noneMatch(Screening::missionEligible)) {
            films = plan(movies, day.plusDays(1), now);
        }
        // 구버전 앱은 공통 times를 읽는다. 신버전은 각 영화의 screenings를 사용한다.
        List<String> times = films.stream().flatMap(film -> film.screenings().stream())
                .filter(Screening::available).map(Screening::time).distinct().sorted().toList();
        return new CinemaSchedule(films, times);
    }

    private static List<Film> plan(List<Movie> movies, LocalDate day, LocalDateTime now) {
        return IntStream.range(0, movies.size())
                .mapToObj(i -> planFilm(movies.get(i), i + 1, day, now)).toList();
    }

    private static Film planFilm(Movie movie, int hall, LocalDate day, LocalDateTime now) {
        LocalDateTime first = day.atTime(10, 0).plusMinutes((hall - 1) % 5 * 10L);
        LocalDateTime closing = day.plusDays(1).atStartOfDay();
        Integer minutes = movie.runtimeMinutes();
        boolean estimated = minutes == null || minutes <= 0 || !first.plusMinutes(minutes).isBefore(closing);
        int runtime = estimated ? DEFAULT_RUNTIME : minutes;
        int interval = (runtime + CLEANING_MINUTES + 9) / 10 * 10;
        List<Screening> screenings = new ArrayList<>();
        for (LocalDateTime start = first; start.plusMinutes(runtime).isBefore(closing);
             start = start.plusMinutes(interval)) {
            screenings.add(screening(start, runtime, now));
        }
        return new Film(movie.rank(), movie.title(), movie.openDate(), movie.audience(),
                movie.source(), movie.posterUrl(), runtime, estimated, hall, day.toString(),
                List.copyOf(screenings));
    }

    // 씨네Q 광교상현 일반 2D 기본 관람료 기준. 행사·쿠폰 등은 연습 요금에 포함하지 않는다.
    // https://www.cineq.co.kr/Theater/Price?TheaterCode=2003
    static Screening screening(LocalDateTime start, int minutes, LocalDateTime now) {
        boolean early = !start.toLocalTime().isAfter(LocalTime.of(11, 0));
        boolean weekend = start.getDayOfWeek().getValue() >= 5 || isHoliday(start.toLocalDate());
        int adult = (early ? 10000 : 13000) + (weekend ? 1000 : 0);
        int teen = early ? 8000 : (weekend ? 11000 : 10000);
        return new Screening(start.toLocalTime().toString(), start.plusMinutes(minutes).toLocalTime().toString(),
                start.isAfter(now), early ? "조조" : "일반", adult, teen, 7000,
                start.isAfter(now.plusMinutes(MISSION_MINUTES)));
    }

    // 우주항공청 월력요항 기준. 고정일 외 설·추석·부처님오신날·대체공휴일·선거일은 해마다 갱신한다.
    private static final Set<Integer> FIXED_HOLIDAYS = Set.of(101, 301, 501, 505, 606, 717, 815, 1003, 1009, 1225);
    private static final Set<Integer> VARIABLE_HOLIDAYS = Set.of(
            20260216, 20260217, 20260218, 20260302, 20260524, 20260525, 20260603, 20260817,
            20260924, 20260925, 20260926, 20261005,
            20270206, 20270207, 20270208, 20270209, 20270503, 20270513, 20270719, 20270816,
            20270914, 20270915, 20270916, 20271004, 20271011, 20271227);

    private static boolean isHoliday(LocalDate day) {
        int monthDay = day.getMonthValue() * 100 + day.getDayOfMonth();
        return FIXED_HOLIDAYS.contains(monthDay) || VARIABLE_HOLIDAYS.contains(day.getYear() * 10000 + monthDay);
    }
}
