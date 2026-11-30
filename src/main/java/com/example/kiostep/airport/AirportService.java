package com.example.kiostep.airport;

import java.net.URI;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.JsonNode;

/**
 * F-P01 공항 셀프 체크인 키오스크에 보여 줄 오늘의 출발편.
 *
 * 인천국제공항공사 「여객편 운항현황」 공공데이터(공공데이터포털)로 오늘 출발하는 여객편을 받아 쓴다.
 * 인증키(airport.service-key)가 없거나, 그 키로 이 API의 활용신청이 되어 있지 않거나, 호출에 실패하면
 * 서버에 넣어 둔 목록으로 대신해 연습은 끊기지 않는다.
 * 좌석과 예약 정보는 공공데이터에 없어 연습용 값을 쓴다.
 */
@Slf4j
@Service
public class AirportService {

    /**
     * 출발편 하나.
     *
     * @param flightId    편명(예: KE703)
     * @param destination 도착 공항 이름(예: 도쿄/나리타)
     * @param departTime  출발 예정 시각 HH:mm
     * @param gate        탑승구. 아직 정해지지 않았으면 빈 글자
     * @param source      incheon(공공데이터) 또는 builtin(서버에 넣어 둔 목록)
     */
    public record Flight(String flightId, String airline, String destination, String departTime,
                         String gate, String terminal, String source) {}

    private static final String URL =
            "http://apis.data.go.kr/B551177/StatusOfPassengerFlightsOdp/getPassengerDeparturesOdp";

    /** 한 번에 보여 줄 편 수. 키오스크 목록이 너무 길어지지 않게 한다. */
    private static final int MAX_FLIGHTS = 12;

    private static final List<Flight> BUILTIN = List.of(
            new Flight("KE703", "대한항공", "도쿄/나리타", "10:10", "253", "T2", "builtin"),
            new Flight("OZ102", "아시아나항공", "도쿄/나리타", "09:00", "112", "T1", "builtin"),
            new Flight("7C1302", "제주항공", "오사카/간사이", "11:25", "104", "T1", "builtin"),
            new Flight("LJ263", "진에어", "후쿠오카", "12:40", "235", "T2", "builtin"),
            new Flight("KE651", "대한항공", "방콕", "17:20", "248", "T2", "builtin"),
            new Flight("OZ741", "아시아나항공", "방콕", "18:30", "118", "T1", "builtin"),
            new Flight("TW251", "티웨이항공", "다낭", "20:05", "126", "T1", "builtin"),
            new Flight("KE081", "대한항공", "뉴욕", "10:00", "251", "T2", "builtin"));

    private final RestClient restClient;
    private final String serviceKey;

    private List<Flight> cached = List.of();
    private LocalDate cachedOn;

    public AirportService(@Value("${airport.service-key:${tago.service-key:}}") String serviceKey) {
        this.serviceKey = serviceKey;
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(3));
        factory.setReadTimeout(Duration.ofSeconds(6));
        this.restClient = RestClient.builder().requestFactory(factory).build();
    }

    /** 서버가 켜지면 공공데이터를 미리 받아 둔다. 기차 시간표처럼 켤 때 로그에서 받았는지 볼 수 있다. */
    @EventListener(ApplicationReadyEvent.class)
    public void warmUp() {
        Thread.ofVirtual().name("getFlights-warm-up").start(() -> {
            var list = getFlights();
            log.info("공항 출발편 {}건 준비 (출처: {})", list.size(), list.isEmpty() ? "-" : list.get(0).source());
        });
    }

    /** 오늘 보여 줄 출발편. 하루에 한 번만 공공데이터를 부르고 그날은 같은 목록을 돌려준다. */
    public synchronized List<Flight> getFlights() {
        LocalDate today = LocalDate.now();
        if (!today.equals(cachedOn) || cached.isEmpty()) {
            List<Flight> fresh = fetch();
            cached = fresh.isEmpty() ? BUILTIN : fresh;
            cachedOn = today;
        }
        return cached;
    }

    /** 인천공항 여객편 운항현황(출발). 실패하면 빈 목록. */
    private List<Flight> fetch() {
        if (serviceKey.isBlank()) {
            log.warn("airport.service-key가 없어 출발편을 받지 않고 넣어 둔 목록을 씁니다.");
            return List.of();
        }
        try {
            String url = URL + "?serviceKey=" + URLEncoder.encode(serviceKey, StandardCharsets.UTF_8)
                    + "&from_time=0000&to_time=2400&lang=K&type=json&numOfRows=300&pageNo=1";
            JsonNode root = restClient.get().uri(URI.create(url)).retrieve().body(JsonNode.class);
            if (root == null) {
                return List.of();
            }
            JsonNode header = root.path("response").path("header");
            if (!"00".equals(header.path("resultCode").asString(""))) {
                log.warn("인천공항 출발편 호출 실패: {} {}",
                        header.path("resultCode").asString(""), header.path("resultMsg").asString(""));
                return List.of();
            }
            // 공공데이터포털 API는 items가 배열이거나 {item: [...]} 모양이다.
            JsonNode items = root.path("response").path("body").path("items");
            if (items.has("item")) {
                items = items.path("item");
            }
            // 같은 편이 공동운항으로 여러 번 나오므로 편명으로 한 번만 담고, 목적지가 골고루 나오게 한다.
            Map<String, Flight> byDestination = new LinkedHashMap<>();
            for (JsonNode f : items.isArray() ? items : List.<JsonNode>of()) {
                String id = f.path("flightId").asString("").strip();
                String dest = f.path("airport").asString("").strip();
                String when = f.path("scheduleDateTime").asString("").strip();
                if (id.isEmpty() || dest.isEmpty() || when.length() < 4) {
                    continue;
                }
                String hhmm = when.substring(when.length() - 4);
                String time = hhmm.substring(0, 2) + ":" + hhmm.substring(2);
                byDestination.putIfAbsent(dest, new Flight(
                        id, f.path("airline").asString("").strip(), dest, time,
                        f.path("gatenumber").asString("").strip(),
                        f.path("terminalid").asString("").strip(), "incheon"));
                if (byDestination.size() >= MAX_FLIGHTS) {
                    break;
                }
            }
            log.info("인천공항 출발편 {}편을 받았습니다.", byDestination.size());
            return new ArrayList<>(byDestination.values());
        } catch (Exception e) {
            // 인증키가 이 API에 등록되지 않았으면 403(등록되지 않은 서비스키)이 온다.
            log.warn("인천공항 출발편 호출 실패: {}", e.getMessage());
            return List.of();
        }
    }
}
