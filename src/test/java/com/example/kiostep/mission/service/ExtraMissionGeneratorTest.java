package com.example.kiostep.mission.service;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.kiostep.airport.AirportService.Flight;
import java.time.LocalTime;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ThreadLocalRandom;
import org.junit.jupiter.api.Test;

/** 공항 미션으로 줄 출발편 고르기. */
class ExtraMissionGeneratorTest {

    private static Flight flight(String id, String time) {
        return new Flight(id, "대한항공", "방콕", time, "248", "T2", "incheon");
    }

    @Test
    void 출발까지_3시간_넘게_남은_편만_미션으로_준다() {
        List<Flight> flights = List.of(flight("KE1", "13:30"), flight("KE2", "15:59"), flight("KE3", "16:00"),
                flight("KE4", "21:10"));
        assertThat(ExtraMissionGenerator.roomyFlights(flights, LocalTime.of(13, 0)))
                .extracting(Flight::flightId)
                .containsExactly("KE3", "KE4");
    }

    @Test
    void 그런_편이_없으면_남은_편_모두에서_고른다() {
        List<Flight> flights = List.of(flight("KE1", "20:30"), flight("KE2", "21:00"));
        assertThat(ExtraMissionGenerator.roomyFlights(flights, LocalTime.of(19, 0))).hasSize(2);
        assertThat(ExtraMissionGenerator.roomyFlights(flights, LocalTime.of(22, 30))).hasSize(2);
    }

    @Test
    void 예약번호와_전자항공권_번호는_미션마다_새로_만든다() {
        ThreadLocalRandom random = ThreadLocalRandom.current();
        Set<String> refs = new HashSet<>();
        Set<String> tickets = new HashSet<>();
        for (int i = 0; i < 20; i++) {
            String ref = ExtraMissionGenerator.bookingRef(random);
            String ticket = ExtraMissionGenerator.eticketNo("KE651", random);
            assertThat(ref).matches("[A-HJ-NP-Z2-9]{6}");
            assertThat(ticket).matches("180\\d{10}");
            refs.add(ref);
            tickets.add(ticket);
        }
        assertThat(refs).hasSizeGreaterThan(1);
        assertThat(tickets).hasSizeGreaterThan(1);
        // 모르는 항공사여도 13자리다.
        assertThat(ExtraMissionGenerator.eticketNo("ZZ123", random)).matches("\\d{13}");
    }

    @Test
    void 본인_확인_방법은_앱과_같은_세_가지다() {
        assertThat(ExtraMissionGenerator.ID_METHODS).containsExactly("passport", "booking", "eticket");
    }
}
