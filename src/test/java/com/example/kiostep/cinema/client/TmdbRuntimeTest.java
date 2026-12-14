package com.example.kiostep.cinema.client;

import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.*;
import static org.springframework.test.web.client.response.MockRestResponseCreators.*;

import com.example.kiostep.cinema.CinemaService.Movie;
import java.io.IOException;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.ObjectMapper;

class TmdbRuntimeTest {
    private final RestClient.Builder builder = RestClient.builder();
    private final MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
    private final TmdbPosters posters = new TmdbPosters(builder.build(), "demo-key");
    private final Movie original = new Movie(3, "연습 영화", "2026-11-10", 1500, "kobis");
    private final Movie confirmed = new Movie(3, "연습 영화", "2026-11-10", 1500, "kobis",
            "https://image.tmdb.org/t/p/w500/confirmed.jpg", 42, null);

    @Test
    void detailUsesOnlyTheIdOfTheConfirmedPoster() {
        server.expect(queryParam("region", "KR")).andRespond(withSuccess("""
                {"results":[
                  {"id":7,"title":"연습 영화","release_date":"2020-11-10","poster_path":"/other.jpg"},
                  {"id":42,"title":"연습 영화","release_date":"2026-11-10","poster_path":"/confirmed.jpg"}]}
                """, MediaType.APPLICATION_JSON));
        server.expect(requestTo("https://api.themoviedb.org/3/movie/42?language=ko-KR&api_key=demo-key"))
                .andRespond(withSuccess("""
                        {"id":42,"runtime":121}
                        """, MediaType.APPLICATION_JSON));

        Movie match = posters.attach(original);
        assertEquals(confirmed, match);
        Movie enriched = posters.withRuntime(match);
        assertEquals(121, enriched.runtimeMinutes());
        assertEquals(confirmed.posterUrl(), enriched.posterUrl());
        String json = new ObjectMapper().writeValueAsString(enriched);
        assertFalse(json.contains("tmdbId"));
        assertFalse(json.contains("demo-key"));
        server.verify();
    }

    @Test
    void missingOrUnverifiedIdNeverTriggersDetailLookup() {
        server.expect(queryParam("region", "KR")).andRespond(withSuccess("""
                {"results":[{"title":"연습 영화","release_date":"2026-11-10","poster_path":"/confirmed.jpg"}]}
                """, MediaType.APPLICATION_JSON));
        Movie noId = posters.attach(original);
        assertEquals(confirmed.posterUrl(), noId.posterUrl());
        assertSame(noId, posters.withRuntime(noId));
        assertSame(original, posters.withRuntime(original));
        server.verify();
    }

    @Test
    void invalidDetailsAndOutagesCannotRemoveConfirmedPosterOrInventRuntime() {
        List<String> invalid = List.of(
                "{\"id\":42}", "{\"id\":42,\"runtime\":null}", "{\"id\":42,\"runtime\":0}",
                "{\"id\":42,\"runtime\":-1}", "{\"id\":42,\"runtime\":130.9}",
                "{\"id\":42,\"runtime\":4294967417}", "{\"id\":7,\"runtime\":121}");
        for (String body : invalid) {
            server.expect(anything()).andRespond(withSuccess(body, MediaType.APPLICATION_JSON));
        }
        server.expect(anything()).andRespond(withStatus(HttpStatus.TOO_MANY_REQUESTS));
        server.expect(anything()).andRespond(withException(new IOException("timeout")));
        for (int i = 0; i < invalid.size() + 2; i++) {
            assertSame(confirmed, posters.withRuntime(confirmed));
        }
        server.verify();
    }
}
