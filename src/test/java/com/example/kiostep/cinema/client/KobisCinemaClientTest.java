package com.example.kiostep.cinema.client;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.*;
import static org.springframework.test.web.client.response.MockRestResponseCreators.*;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

class KobisCinemaClientTest {
    private final RestClient.Builder builder = RestClient.builder();
    private final MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
    private final KobisCinemaClient client = new KobisCinemaClient("kobis-demo", "tmdb-demo", builder.build());
    private final LocalDate day = LocalDate.of(2026, 12, 6);

    private void boxOffice() {
        server.expect(queryParam("targetDt", "20261206")).andRespond(withSuccess("""
                {"boxOfficeResult":{"dailyBoxOfficeList":[{"rank":"2","movieNm":"영화 & 연습",
                   "openDt":"2026-11-10","audiAcc":"3200000000"}]}}
                """, MediaType.APPLICATION_JSON));
    }

    @Test
    void koreanTitleIsEncodedAndRuntimeFailureKeepsOnlyTheConfirmedPoster() {
        boxOffice();
        server.expect(request -> assertTrue(request.getURI().getRawQuery().contains("%26")))
                .andExpect(queryParam("language", "ko-KR"))
                .andRespond(withSuccess("""
                        {"results":[
                          {"title":"영화 & 연습","release_date":"2026-05-01","poster_path":"/old.jpg"},
                          {"id":9,"title":"영화&연습","release_date":"2026-11-10","poster_path":"/right.jpg"}
                        ]}
                        """, MediaType.APPLICATION_JSON));
        server.expect(queryParam("api_key", "tmdb-demo")).andRespond(withStatus(HttpStatus.SERVICE_UNAVAILABLE));
        var movie = client.fetch(day).getFirst();
        assertEquals("https://image.tmdb.org/t/p/w500/right.jpg", movie.posterUrl());
        assertEquals(3200000000L, movie.audience());
        assertEquals(2, movie.rank());
        assertNull(movie.runtimeMinutes());
        server.verify();
    }

    @Test
    void invalidCredentialsMalformedResponsesAndUnverifiedPostersYieldNoRows() {
        server.expect(queryParam("key", "kobis-demo")).andRespond(withStatus(HttpStatus.UNAUTHORIZED));
        server.expect(queryParam("key", "kobis-demo"))
                .andRespond(withSuccess("{\"faultInfo\":{}}", MediaType.APPLICATION_JSON));
        boxOffice();
        server.expect(queryParam("api_key", "tmdb-demo"))
                .andRespond(withSuccess("{\"results\":null}", MediaType.APPLICATION_JSON));
        boxOffice();
        server.expect(queryParam("api_key", "tmdb-demo")).andRespond(withSuccess("""
                {"results":[{"title":"영화 & 연습","release_date":"2026-11-10","poster_path":"//other.example/a.jpg"}]}
                """, MediaType.APPLICATION_JSON));
        for (int i = 0; i < 4; i++) {
            assertTrue(client.fetch(day).isEmpty());
        }
        server.verify();
    }
}
