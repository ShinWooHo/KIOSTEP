package com.example.kiostep.airport;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.kiostep.airport.AirportService.Departure;
import com.example.kiostep.airport.AirportService.Flight;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 공항 키오스크 목록: 항공사 목록이 하루 내내 같고, 항공사마다 체크인할 수 있는 편을 보여 준다. */
class AirportServiceTest {

    private static Departure dep(String id, String dest, String time) {
        return new Departure(new Flight(id, "", dest, time, "", "T1", "incheon"), LocalTime.parse(time));
    }

    private static List<String> airlines(List<Flight> list) {
        List<String> codes = new ArrayList<>();
        for (Flight f : list) {
            String c = AirportService.airlineCode(f.flightId());
            if (!codes.contains(c)) {
                codes.add(c);
            }
        }
        return codes;
    }

    private final List<Departure> today = List.of(
            dep("CA101", "베이징", "08:00"), dep("CA103", "상하이", "09:00"), dep("CA105", "청두", "19:00"),
            dep("OZ101", "도쿄", "09:30"), dep("OZ103", "방콕", "18:00"),
            dep("KE101", "오사카", "10:00"), dep("KE103", "뉴욕", "15:00"), dep("KE105", "파리", "16:00"),
            dep("KE107", "런던", "17:00"), dep("KE109", "로마", "20:00"),
            dep("MU101", "상하이", "11:00"));

    @Test
    void 항공사_순서는_국내_먼저_그다음_오늘_편이_많은_순이고_시간이_지나도_같다() {
        List<Flight> morning = AirportService.kioskList(today, LocalTime.of(7, 0));
        List<Flight> afternoon = AirportService.kioskList(today, LocalTime.of(13, 0));
        assertThat(airlines(morning)).containsExactly("KE", "OZ", "CA", "MU");
        // 오후에는 MU의 편이 끝나 빠질 뿐, 남은 항공사의 순서는 그대로다.
        assertThat(airlines(afternoon)).containsExactly("KE", "OZ", "CA");
    }

    @Test
    void 항공사마다_체크인할_수_있는_편을_이른_순으로_3개까지() {
        List<Flight> list = AirportService.kioskList(today, LocalTime.of(13, 0));
        assertThat(list.stream().filter(f -> f.flightId().startsWith("KE")).map(Flight::flightId))
                .containsExactly("KE103", "KE105", "KE107");
        assertThat(list.stream().filter(f -> f.flightId().startsWith("CA")).map(Flight::flightId))
                .containsExactly("CA105");
    }
}
