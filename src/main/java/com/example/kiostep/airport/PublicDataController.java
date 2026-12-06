package com.example.kiostep.airport;

import com.example.kiostep.cinema.CinemaService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 공항·영화관 키오스크가 쓰는 공공데이터(출발편, 상영작). */
@Tag(name = "PublicData", description = "공항 출발편(인천공항), 영화 상영작(KOBIS)")
@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class PublicDataController {

    private final AirportService airportService;
    private final CinemaService cinemaService;

    /**
     * F-P01 지금 체크인할 수 있는 오늘의 출발편. 공공데이터를 못 받으면 넣어 둔 목록(source = builtin).
     * lang은 키오스크 화면 언어(K 국문, E 영문, J 일문, C 중문)로, 목적지·항공사 이름이 그 언어로 온다.
     */
    @Operation(summary = "공항 셀프 체크인: 지금 체크인할 수 있는 오늘의 출발편")
    @GetMapping("/airport/flights")
    public List<AirportService.Flight> flights(
            @org.springframework.web.bind.annotation.RequestParam(defaultValue = "K") String lang) {
        return airportService.getFlights(lang);
    }

    /** F-V01 오늘의 상영작과 상영 시작 시각. 공공데이터를 못 받으면 넣어 둔 목록(source = builtin). */
    @Operation(summary = "영화관: 상영작(일별 박스오피스)과 상영 시각")
    @GetMapping("/cinema/movies")
    public Movies movies() {
        return new Movies(cinemaService.getMovies(), CinemaService.SHOW_TIMES);
    }

    public record Movies(List<CinemaService.Movie> movies, List<String> times) {}
}
