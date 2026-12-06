package com.example.kiostep.mission.service;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.kiostep.airport.AirportService.Flight;
import java.time.LocalTime;
import java.util.List;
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
}
