package com.example.kiostep.cinema.client;

import com.example.kiostep.cinema.CinemaService.Movie;
import java.time.Duration;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CompletionException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.JsonNode;

/** 선택적 DB 가져오기 전용 클라이언트. 앱의 영화 조회와 미션 생성에서는 사용하지 않는다. */
@Slf4j
@Component
@ConditionalOnProperty(name = "cinema.import-on-start", havingValue = "true")
public class KobisCinemaClient {
    private static final String URL =
            "https://www.kobis.or.kr/kobisopenapi/webservice/rest/boxoffice/searchDailyBoxOfficeList.json"
                    + "?key={key}&targetDt={date}";

    private final RestClient client;
    private final String key;
    private final TmdbPosters posters;

    @Autowired
    public KobisCinemaClient(@Value("${kobis.key:}") String key, @Value("${tmdb.key:}") String tmdbKey) {
        this(key, tmdbKey, createClient());
    }

    public KobisCinemaClient(String key, String tmdbKey, RestClient client) {
        this.key = key.strip();
        this.client = client;
        this.posters = new TmdbPosters(client, tmdbKey);
    }

    private static RestClient createClient() {
        var factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(3));
        factory.setReadTimeout(Duration.ofSeconds(5));
        return RestClient.builder().requestFactory(factory).build();
    }

    /** 확인된 영화만 원래 순위대로 반환한다. 빈 결과는 기존 DB를 유지하라는 의미다. */
    public List<Movie> fetch(LocalDate day) {
        if (key.isBlank() || !posters.enabled()) {
            log.warn("KOBIS 또는 TMDB 키가 없어 영화 가져오기를 건너뜁니다.");
            return List.of();
        }
        try {
            var tasks = boxOffice(day).stream()
                    .map(movie -> CompletableFuture.supplyAsync(
                            () -> posters.withRuntime(posters.attach(movie)), Thread::startVirtualThread))
                    .toList();
            // 한 편이라도 포스터 검색에 실패하면 일부 결과로 기존 목록을 덮어쓰지 않는다.
            CompletableFuture.allOf(tasks.toArray(CompletableFuture[]::new)).join();
            return tasks.stream().map(CompletableFuture::join)
                    .filter(movie -> movie.posterUrl() != null).toList();
        } catch (CompletionException e) {
            // 예외 메시지와 요청 URL에 인증키가 포함될 수 있어 예외 종류만 기록한다.
            log.warn("TMDB 포스터 검색 실패 ({}): {}", day, e.getCause().getClass().getSimpleName());
        } catch (RuntimeException e) {
            log.warn("KOBIS 일별 박스오피스 조회 실패 ({}): {}", day, e.getClass().getSimpleName());
        }
        return List.of();
    }

    private List<Movie> boxOffice(LocalDate day) {
        JsonNode root = client.get().uri(URL, key, day.format(DateTimeFormatter.BASIC_ISO_DATE))
                .retrieve().body(JsonNode.class);
        JsonNode rows = root == null ? null : root.path("boxOfficeResult").path("dailyBoxOfficeList");
        if (rows == null || !rows.isArray()) {
            throw new IllegalStateException("KOBIS 일별 박스오피스 응답 형식이 올바르지 않습니다.");
        }
        List<Movie> movies = new ArrayList<>();
        for (JsonNode row : rows) {
            String title = row.path("movieNm").asString("").strip();
            int rank = row.path("rank").asInt(0);
            if (title.isEmpty() || rank < 1 || rank > 10) {
                throw new IllegalStateException("KOBIS 영화 제목 또는 순위가 올바르지 않습니다.");
            }
            movies.add(new Movie(rank, title, row.path("openDt").asString(""),
                    row.path("audiAcc").asLong(0), "kobis"));
        }
        return movies;
    }
}
