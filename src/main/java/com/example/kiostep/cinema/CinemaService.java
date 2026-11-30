package com.example.kiostep.cinema;

import java.net.URI;
import java.time.Duration;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.JsonNode;

/**
 * F-V01 영화관 키오스크에 보여 줄 상영작.
 *
 * 영화진흥위원회 영화관입장권통합전산망(KOBIS)의 일별 박스오피스 공공데이터로 어제의 1~10위를 받아 쓴다.
 * 인증키(kobis.key)가 없거나 호출에 실패하면 서버에 넣어 둔 목록으로 대신해, 연습은 끊기지 않는다.
 * 상영 시간과 좌석은 공공데이터에 없어 연습용 값을 쓴다.
 */
@Slf4j
@Service
public class CinemaService {

    /** 영화 한 편. source는 kobis(공공데이터) 또는 builtin(서버에 넣어 둔 목록). */
    public record Movie(int rank, String title, String openDate, long audience, String source) {}

    /** 상영 시작 시각(연습용). 모든 영화가 같다. 앱의 화면과 미션이 이 값을 함께 쓴다. */
    public static final List<String> SHOW_TIMES = List.of("10:20", "12:50", "15:20", "17:50", "20:20");

    /** 공공데이터를 못 받았을 때 쓰는 목록. 오래된 한국 영화로 채워 둔다. */
    private static final List<String> BUILTIN = List.of(
            "국제시장", "명량", "극한직업", "7번방의 선물", "광해, 왕이 된 남자",
            "변호인", "베테랑", "암살", "택시운전사", "신과함께-죄와 벌");

    private static final String URL =
            "http://www.kobis.or.kr/kobisopenapi/webservice/rest/boxoffice/searchDailyBoxOfficeList.json";

    private final RestClient restClient;
    private final String key;

    private List<Movie> cached = List.of();
    private LocalDate cachedOn;

    public CinemaService(@Value("${kobis.key:}") String key) {
        this.key = key;
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(3));
        factory.setReadTimeout(Duration.ofSeconds(5));
        this.restClient = RestClient.builder().requestFactory(factory).build();
    }

    /** 서버가 켜지면 공공데이터를 미리 받아 둔다. 기차 시간표처럼 켤 때 로그에서 받았는지 볼 수 있다. */
    @EventListener(ApplicationReadyEvent.class)
    public void warmUp() {
        Thread.ofVirtual().name("getMovies-warm-up").start(() -> {
            var list = getMovies();
            log.info("영화 상영작 {}건 준비 (출처: {})", list.size(), list.isEmpty() ? "-" : list.get(0).source());
        });
    }

    /** 오늘 보여 줄 상영작. 하루에 한 번만 공공데이터를 부르고 그날은 같은 목록을 돌려준다. */
    public synchronized List<Movie> getMovies() {
        LocalDate today = LocalDate.now();
        if (!today.equals(cachedOn) || cached.isEmpty()) {
            List<Movie> fresh = fetch(today.minusDays(1));
            cached = fresh.isEmpty() ? builtin() : fresh;
            cachedOn = today;
        }
        return cached;
    }

    /** KOBIS 일별 박스오피스. 박스오피스는 전날 것까지 나온다. 실패하면 빈 목록. */
    private List<Movie> fetch(LocalDate day) {
        if (key.isBlank()) {
            log.warn("kobis.key가 없어 박스오피스를 받지 않고 넣어 둔 영화 목록을 씁니다.");
            return List.of();
        }
        try {
            String url = URL + "?key=" + key
                    + "&targetDt=" + day.format(DateTimeFormatter.BASIC_ISO_DATE);
            JsonNode root = restClient.get().uri(URI.create(url)).retrieve().body(JsonNode.class);
            JsonNode list = root == null ? null
                    : root.path("boxOfficeResult").path("dailyBoxOfficeList");
            if (list == null || !list.isArray()) {
                log.warn("KOBIS 박스오피스 응답을 읽지 못했습니다: {}",
                        root == null ? "빈 응답" : root.path("faultInfo").path("message").asString(""));
                return List.of();
            }
            List<Movie> movies = new ArrayList<>();
            for (JsonNode m : list) {
                String title = m.path("movieNm").asString("").strip();
                if (title.isEmpty()) {
                    continue;
                }
                movies.add(new Movie(
                        parseInt(m.path("rank").asString("0")), title,
                        m.path("openDt").asString(""),
                        parseLong(m.path("audiAcc").asString("0")), "kobis"));
            }
            log.info("KOBIS 박스오피스 {}편을 받았습니다({}).", movies.size(), day);
            return movies;
        } catch (Exception e) {
            log.warn("KOBIS 박스오피스 호출 실패: {}", e.getMessage());
            return List.of();
        }
    }

    private static List<Movie> builtin() {
        List<Movie> movies = new ArrayList<>();
        for (int i = 0; i < BUILTIN.size(); i++) {
            movies.add(new Movie(i + 1, BUILTIN.get(i), "", 0, "builtin"));
        }
        return movies;
    }

    private static int parseInt(String s) {
        try {
            return Integer.parseInt(s.strip());
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    private static long parseLong(String s) {
        try {
            return Long.parseLong(s.strip());
        } catch (NumberFormatException e) {
            return 0;
        }
    }
}
