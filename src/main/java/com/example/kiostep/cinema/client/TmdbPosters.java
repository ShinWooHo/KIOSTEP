package com.example.kiostep.cinema.client;

import com.example.kiostep.cinema.CinemaService.Movie;
import java.text.Normalizer;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.Locale;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import tools.jackson.databind.JsonNode;

/** KOBIS와 제목·개봉일이 일치하는 TMDB 영화의 포스터와 러닝타임을 조회한다. */
@Slf4j
final class TmdbPosters {
    private static final String SEARCH = "https://api.themoviedb.org/3/search/movie"
            + "?query={title}&language=ko-KR&region=KR&include_adult=false&api_key={key}";
    private static final String DETAILS = "https://api.themoviedb.org/3/movie/{id}?language=ko-KR&api_key={key}";
    private static final String IMAGES = "https://image.tmdb.org/t/p/w500";

    private final RestClient client;
    private final String key;

    TmdbPosters(RestClient client, String key) {
        this.client = client;
        this.key = key.strip();
    }

    boolean enabled() {
        return !key.isBlank();
    }

    /** 정상 응답에서 일치하지 않는 영화만 제외한다. 검색 장애는 호출자에 전달해 그날의 갱신을 보류한다. */
    Movie attach(Movie movie) {
        JsonNode response = client.get().uri(SEARCH, movie.title(), key).retrieve().body(JsonNode.class);
        if (response == null || !response.path("results").isArray()) {
            throw new IllegalStateException("TMDB 영화 검색 결과가 없습니다.");
        }
        JsonNode matched = match(movie, response.path("results"));
        if (matched == null) {
            return movie;
        }
        return new Movie(movie.rank(), movie.title(), movie.openDate(),
                movie.audience(), movie.source(), IMAGES + matched.path("poster_path").asString(),
                positiveInt(matched.path("id")), null);
    }

    /** 검색으로 확인한 작품만 조회한다. 상세 정보가 없으면 포스터를 그대로 유지한다. */
    Movie withRuntime(Movie movie) {
        Integer id = movie.tmdbId();
        if (!enabled() || id == null || id <= 0 || movie.posterUrl() == null) {
            return movie;
        }
        try {
            JsonNode details = client.get().uri(DETAILS, id, key).retrieve().body(JsonNode.class);
            if (details == null || !id.equals(positiveInt(details.path("id")))) {
                return movie;
            }
            Integer minutes = positiveInt(details.path("runtime"));
            if (minutes != null) {
                return new Movie(movie.rank(), movie.title(), movie.openDate(), movie.audience(),
                        movie.source(), movie.posterUrl(), id, minutes);
            }
        } catch (RestClientResponseException e) {
            log.warn("TMDB 러닝타임 조회 실패 (HTTP {})", e.getStatusCode().value());
        } catch (RuntimeException e) {
            log.warn("TMDB 러닝타임 조회 실패 ({})", e.getClass().getSimpleName());
        }
        return movie;
    }

    private static Integer positiveInt(JsonNode value) {
        return value.isIntegralNumber() && value.canConvertToInt() && value.intValue() > 0
                ? value.intValue() : null;
    }

    private static JsonNode match(Movie movie, JsonNode results) {
        String title = normalize(movie.title());
        LocalDate opened = date(movie.openDate());
        if (title.isBlank() || opened == null) {
            return null;
        }
        // KR 기준 개봉일이 다르면 재개봉·동명 작품으로 오인할 수 있어 가장 가까운 날짜로 대체하지 않는다.
        JsonNode matched = null;
        for (JsonNode item : results) {
            if (item.path("adult").asBoolean(false)
                    || !opened.equals(date(item.path("release_date").asString("")))) {
                continue;
            }
            // 한국어 제목에 있는 특별판·감독판 등의 표기를 원제로 우회하지 않는다.
            String localized = item.path("title").asString("");
            String name = localized.isBlank() ? item.path("original_title").asString("") : localized;
            if (!title.equals(normalize(name))) {
                continue;
            }
            String path = item.path("poster_path").asString("");
            if (matched != null || !path.matches("/[A-Za-z0-9_-]+\\.(jpg|png|webp)")) {
                return null; // 둘 이상 일치하거나 포스터가 없으면 제외한다.
            }
            matched = item;
        }
        return matched;
    }

    private static String normalize(String title) {
        return Normalizer.normalize(title, Normalizer.Form.NFKC)
                .toLowerCase(Locale.ROOT).replaceAll("[^\\p{L}\\p{N}]", "");
    }

    private static LocalDate date(String value) {
        try {
            return LocalDate.parse(value);
        } catch (DateTimeParseException e) {
            return null;
        }
    }
}
