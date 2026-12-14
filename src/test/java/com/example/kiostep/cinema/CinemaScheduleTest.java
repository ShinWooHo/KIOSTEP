package com.example.kiostep.cinema;

import static org.junit.jupiter.api.Assertions.*;

import com.example.kiostep.cinema.CinemaService.Movie;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;
import org.junit.jupiter.api.Test;

class CinemaScheduleTest {
    private static final LocalDate MONDAY = LocalDate.of(2026, 12, 7);
    private static final Movie SHORT = new Movie(1, "영화 A", "2026-12-03", 500, "kobis", "/a.jpg", 42, 88);
    private static final Movie LONG = new Movie(8, "영화 B", "2026-12-04", 100, "kobis", "/b.jpg", 43, 166);

    @Test
    void weekdayWeekendAndHolidayPricesUseScreeningStartNotPurchaseTime() {
        var now = MONDAY.atTime(9, 0);
        for (int i = 0; i < 7; i++) {
            LocalDate date = MONDAY.plusDays(i);
            boolean weekend = i >= 4;
            var early = CinemaSchedule.screening(date.atTime(11, 0), 110, now);
            var regular = CinemaSchedule.screening(date.atTime(11, 1), 110, now);
            assertEquals("조조", early.priceType());
            assertEquals("일반", regular.priceType());
            assertEquals(weekend ? 11000 : 10000, early.adultPrice());
            assertEquals(8000, early.teenPrice());
            assertEquals(weekend ? 14000 : 13000, regular.adultPrice());
            assertEquals(weekend ? 11000 : 10000, regular.teenPrice());
            assertEquals(14000, early.total(0, 0, 2));
            assertEquals(14000, regular.total(0, 0, 2));
            assertEquals(weekend ? 18000 : 17000, early.total(1, 0, 1));
            assertEquals(weekend ? 32000 : 30000, regular.total(1, 1, 1));
        }
        for (var holiday : List.of("2026-05-05", "2026-09-24", "2027-02-09", "2027-12-27")) {
            var start = LocalDate.parse(holiday).atTime(13, 0);
            assertEquals(14000, CinemaSchedule.screening(start, 90, start.minusDays(1)).adultPrice());
        }
    }

    @Test
    void hallsStartAtDifferentTimesAndRoundUpAfterCleaning() {
        var schedule = CinemaSchedule.create(List.of(SHORT, LONG), MONDAY.atTime(9, 0));
        var a = schedule.movies().getFirst();
        var b = schedule.movies().getLast();
        assertEquals(1, a.hall());
        assertEquals(2, b.hall());
        assertEquals(8, b.rank());
        assertEquals("10:00", a.screenings().get(0).time());
        assertEquals("11:28", a.screenings().get(0).endTime());
        assertEquals("11:50", a.screenings().get(1).time());
        assertEquals("10:10", b.screenings().get(0).time());
        assertEquals("12:56", b.screenings().get(0).endTime());
        assertEquals("13:20", b.screenings().get(1).time());
        assertTrue(a.screenings().size() > b.screenings().size());
        for (var film : schedule.movies()) {
            LocalTime previous = null;
            for (var screening : film.screenings()) {
                LocalTime start = LocalTime.parse(screening.time());
                LocalTime end = LocalTime.parse(screening.endTime());
                assertEquals(film.runtimeMinutes(), Duration.between(start, end).toMinutes());
                assertEquals(0, start.getMinute() % 10);
                if (previous != null) {
                    assertTrue(Duration.between(previous, start).toMinutes() >= 20);
                }
                previous = end;
            }
        }
    }

    @Test
    void elapsedShowsAreDisabledAndMissionsAllowTimeToFinish() {
        var schedule = CinemaSchedule.create(List.of(SHORT, LONG), MONDAY.atTime(10, 5));
        var a = schedule.movies().getFirst().screenings().getFirst();
        var b = schedule.movies().getLast().screenings().getFirst();
        assertFalse(a.available());
        assertTrue(b.available());
        assertFalse(b.missionEligible());
        assertFalse(schedule.missionChoices().isEmpty());
        assertTrue(schedule.missionChoices().stream().allMatch(c ->
                c.screening().available() && LocalTime.parse(c.screening().time()).isAfter(LocalTime.of(10, 10))));
        assertFalse(CinemaSchedule.create(List.of(SHORT), MONDAY.atTime(10, 0))
                .movies().getFirst().screenings().getFirst().available());
    }

    @Test
    void afterLastShowTheEntireScheduleAdvancesWithTheNextDaysPrices() {
        var thursday = MONDAY.plusDays(3);
        var schedule = CinemaSchedule.create(List.of(SHORT, LONG), thursday.atTime(23, 59));
        assertFalse(schedule.missionChoices().isEmpty());
        for (var film : schedule.movies()) {
            assertEquals("2026-12-11", film.showDate());
            assertEquals(11000, film.screenings().getFirst().adultPrice());
            assertTrue(film.screenings().stream().allMatch(CinemaSchedule.Screening::available));
        }
        assertEquals("2027-01-01", CinemaSchedule.create(List.of(LONG),
                LocalDateTime.parse("2026-12-31T23:58")).movies().getFirst().showDate());
    }

    @Test
    void absentOrUnusableRuntimeIsClearlyMarkedAsPractice() {
        var movie = new Movie(1, "영화 A", "2026-12-03", 500, "kobis", "/a.jpg");
        var fallback = CinemaSchedule.create(List.of(movie), MONDAY.atTime(8, 0)).movies().getFirst();
        assertTrue(fallback.runtimeEstimated());
        assertEquals(120, fallback.runtimeMinutes());
        assertEquals("12:20", fallback.screenings().get(1).time());
    }
}
