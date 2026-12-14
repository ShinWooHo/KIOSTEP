package com.example.kiostep.airport;

import java.net.URI;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationStartedEvent;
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
            "https://apis.data.go.kr/B551177/StatusOfPassengerFlightsOdp/getPassengerDeparturesOdp";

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

    /** 출발 시각(지연되면 바뀐 시각)이 붙은 오늘의 출발편 하나. */
    record Departure(Flight flight, LocalTime departAt) {}

    /** 언어 하나(K·E·J·C)로 받은 오늘 하루치 출발편 전체(시각 순). 보여 줄 때 지난 편을 거른다. */
    private static final class Day {
        List<Departure> today = List.of();
        LocalDate fetchedOn;
        Instant lastTry = Instant.EPOCH;
        /** 뒤에서 받는 중인지. 받는 동안 또 받으러 가지 않는다. */
        boolean refreshing;
        /** 지난번에 못 받은 시간대가 있었는지. 있으면 곧 다시 받아 채운다. */
        boolean partial;
    }

    /** 공공데이터에서 받은 결과. [complete]가 false면 못 받은 시간대가 있다. */
    private record Fetched(List<Departure> list, boolean complete) {}

    /** 키오스크 화면 언어별로 따로 받아 둔다(목적지·항공사 이름이 그 언어로 온다). */
    private final Map<String, Day> days = new java.util.HashMap<>();

    /** 공공데이터가 주는 언어: 국문 K, 영문 E, 일문 J, 중문 C. */
    public static final List<String> LANGS = List.of("K", "E", "J", "C");

    /** 같은 날에도 이만큼 지나면 다시 받아 지연·결항·탑승구 변경을 반영한다. */
    private static final Duration REFRESH_AFTER = Duration.ofHours(1);

    /** 공공데이터를 못 받았을 때 다시 시도하기까지 기다리는 시간. */
    private static final Duration RETRY_AFTER = Duration.ofMinutes(2);

    /** 국제선 키오스크 체크인은 보통 출발 1시간 전에 마감한다(항공사마다 조금 다르다). */
    static final Duration CHECKIN_CLOSES_BEFORE = Duration.ofMinutes(60);

    public AirportService(@Value("${airport.service-key:${tago.service-key:}}") String serviceKey) {
        this.serviceKey = serviceKey;
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        // 시간대 하나(2시간)씩 받아도 응답이 느릴 때가 있어 넉넉히 기다린다.
        factory.setConnectTimeout(Duration.ofSeconds(5));
        factory.setReadTimeout(Duration.ofSeconds(15));
        this.restClient = RestClient.builder().requestFactory(factory).build();
    }

    /**
     * 서버가 켜지면 네 언어 모두 공공데이터를 미리 받아 둔다. 켤 때 로그에서 받았는지 볼 수 있다.
     * 기차 시간표 가져오기(2분쯤)가 끝나기를 기다리지 않도록 준비 완료(Ready)가 아니라 시작(Started) 때 한다.
     */
    @EventListener(ApplicationStartedEvent.class)
    public void warmUp() {
        Thread.ofVirtual().name("flights-warm-up").start(() -> {
            for (String lang : LANGS) {
                Day day;
                synchronized (this) {
                    day = days.computeIfAbsent(lang, k -> new Day());
                    day.refreshing = true;
                    day.lastTry = Instant.now();
                }
                refresh(lang, day);
            }
        });
    }

    /**
     * 지금 체크인할 수 있는 출발편. 기차처럼 체크인이 아직 안 끝난 편(출발 1시간 전까지)만, 이른 시각부터 보여 준다.
     * <ul>
     *   <li>날짜가 바뀌면 그날 것을 새로 받고, 같은 날에도 1시간마다 다시 받는다.</li>
     *   <li>공공데이터를 못 받았으면 넣어 둔 목록을 쓰고 10분마다 다시 받아 본다.</li>
     *   <li>오늘 남은 편이 없으면(밤늦게) 넣어 둔 목록을 쓴다.</li>
     * </ul>
     */
    public List<Flight> getFlights() {
        return getFlights("K");
    }

    /** [lang](K·E·J·C) 화면에 보여 줄 출발편. 모르는 언어면 국문. */
    public synchronized List<Flight> getFlights(String lang) {
        List<Flight> list = kioskList(day(lang).today, LocalTime.now());
        return list.isEmpty() ? BUILTIN : list;
    }

    /** 키오스크 첫 화면에 보여 줄 항공사 수. */
    static final int MAX_AIRLINES = 12;

    /** 항공사마다 예약 화면에 보여 줄 편 수. */
    static final int FLIGHTS_PER_AIRLINE = 3;

    /** 국내 항공사는 이 순서로 먼저 보여 준다(편명 앞 두 글자). 나머지는 오늘 편이 많은 순서. */
    static final List<String> AIRLINE_ORDER = List.of("KE", "OZ", "7C", "LJ", "TW", "ZE", "BX", "RS", "YP");

    /** 편명 앞 두 글자(항공사 코드). */
    static String airlineCode(String flightId) {
        return flightId.length() >= 2 ? flightId.substring(0, 2).toUpperCase() : flightId;
    }

    /**
     * 키오스크 목록. 실제 공용 키오스크처럼 항공사 목록이 하루 내내 바뀌지 않게,
     * 오늘 하루 전체 편 수로 항공사를 고르고 순서를 정한다(국내 항공사 먼저, 그다음 편이 많은 순).
     * 그 가운데 지금 체크인할 수 있는 편이 있는 항공사만, 항공사마다 이른 편부터 3개씩 담는다.
     * 앱은 이 순서대로 항공사 단추를 그린다.
     */
    static List<Flight> kioskList(List<Departure> today, LocalTime now) {
        Map<String, Integer> count = new LinkedHashMap<>();
        for (Departure d : today) {
            count.merge(airlineCode(d.flight().flightId()), 1, Integer::sum);
        }
        List<String> airlines = new ArrayList<>(count.keySet());
        airlines.sort(java.util.Comparator
                .comparingInt((String c) -> AIRLINE_ORDER.contains(c) ? AIRLINE_ORDER.indexOf(c) : AIRLINE_ORDER.size())
                .thenComparing(c -> -count.get(c))
                .thenComparing(c -> c));
        List<Flight> open = upcoming(today, now, Integer.MAX_VALUE, false);
        List<Flight> result = new ArrayList<>();
        int shown = 0;
        for (String code : airlines) {
            if (shown >= MAX_AIRLINES) {
                break;
            }
            List<Flight> mine = new ArrayList<>();
            java.util.Set<String> destinations = new java.util.HashSet<>();
            for (Flight f : open) {
                if (airlineCode(f.flightId()).equals(code) && destinations.add(f.destination())) {
                    mine.add(f);
                    if (mine.size() >= FLIGHTS_PER_AIRLINE) {
                        break;
                    }
                }
            }
            if (!mine.isEmpty()) {
                result.addAll(mine);
                shown++;
            }
        }
        return result;
    }

    /**
     * 미션으로 줄 수 있는 오늘 남은 출발편 전체(국문). 키오스크 목록(가장 이른 12편)보다 늦은 편까지 담아,
     * 미션을 받고 조금 뒤에 해도 체크인이 끝나 있지 않은 편을 고를 수 있게 한다. 없으면 넣어 둔 목록.
     */
    public synchronized List<Flight> getMissionFlights() {
        List<Flight> upcoming = upcoming(day("K").today, LocalTime.now(), Integer.MAX_VALUE);
        return upcoming.isEmpty() ? BUILTIN : upcoming;
    }

    /**
     * [lang]으로 받아 둔 오늘 출발편. 날짜가 바뀌었거나 오래됐으면 뒤에서 새로 받는다.
     * 받는 동안(수 초) 앱을 기다리게 하지 않고, 갖고 있는 목록(없으면 넣어 둔 목록)으로 바로 답한다.
     */
    private Day day(String lang) {
        String l = LANGS.contains(lang) ? lang : "K";
        Day day = days.computeIfAbsent(l, k -> new Day());
        LocalDate date = LocalDate.now();
        if (day.fetchedOn != null && !date.equals(day.fetchedOn)) {
            day.today = List.of(); // 어제 받은 편은 오늘 편이 아니다
        }
        boolean fresh = date.equals(day.fetchedOn) && !day.today.isEmpty() && !day.partial;
        Instant now = Instant.now();
        if (!day.refreshing && now.isAfter(day.lastTry.plus(fresh ? REFRESH_AFTER : RETRY_AFTER))) {
            day.refreshing = true;
            day.lastTry = now;
            Thread.ofVirtual().name("flights-" + l).start(() -> refresh(l, day));
        }
        return day;
    }

    /** 공공데이터에서 [lang]의 오늘 편을 받아 [day]에 담는다. 실패하면 같은 날 받아 둔 목록은 그대로 둔다. */
    private void refresh(String lang, Day day) {
        LocalDate date = LocalDate.now();
        Fetched fresh = fetch(lang);
        synchronized (this) {
            if (!fresh.list().isEmpty()) {
                if (fresh.complete() || !date.equals(day.fetchedOn)) {
                    day.today = fresh.list();
                } else {
                    // 일부 시간대만 받았으면, 같은 날 받아 둔 편과 합친다(새로 받은 편이 우선).
                    Map<String, Departure> merged = new LinkedHashMap<>();
                    fresh.list().forEach(d -> merged.put(d.flight().flightId(), d));
                    day.today.forEach(d -> merged.putIfAbsent(d.flight().flightId(), d));
                    List<Departure> list = new ArrayList<>(merged.values());
                    list.sort(java.util.Comparator.comparing(Departure::departAt));
                    day.today = list;
                }
                day.fetchedOn = date;
                day.partial = !fresh.complete();
            }
            day.refreshing = false;
        }
    }

    /** [departures] 가운데 [now]에 아직 체크인할 수 있는 편을, 목적지가 겹치지 않게 이른 시각부터 고른다. */
    static List<Flight> upcoming(List<Departure> departures, LocalTime now) {
        return upcoming(departures, now, MAX_FLIGHTS);
    }

    static List<Flight> upcoming(List<Departure> departures, LocalTime now, int max) {
        return upcoming(departures, now, max, true);
    }

    /** [uniqueDestination]이면 같은 목적지는 가장 이른 편 하나만. */
    static List<Flight> upcoming(List<Departure> departures, LocalTime now, int max, boolean uniqueDestination) {
        LocalTime cutoff = now.plus(CHECKIN_CLOSES_BEFORE);
        if (cutoff.isBefore(now)) {
            return List.of(); // 밤 11시가 넘으면 오늘 편은 모두 체크인이 끝났다.
        }
        Map<String, Flight> picked = new LinkedHashMap<>();
        for (Departure d : departures) {
            if (!d.departAt().isAfter(cutoff)) {
                continue;
            }
            picked.putIfAbsent(uniqueDestination ? d.flight().destination() : d.flight().flightId(), d.flight());
            if (picked.size() >= max) {
                break;
            }
        }
        return new ArrayList<>(picked.values());
    }

    /** 활용가이드의 터미널 코드(P01·P02·P03)를 앱에 보여 줄 이름으로 바꾼다. */
    static String terminal(String code) {
        return switch (code) {
            case "P01" -> "T1";
            case "P02" -> "탑승동";
            case "P03" -> "T2";
            default -> code;
        };
    }

    /** "HHMM" 또는 "yyyyMMddHHmm"의 끝 네 자리를 시각으로. 읽을 수 없으면 null. */
    private static LocalTime hhmm(String s) {
        if (s == null || s.length() < 4) {
            return null;
        }
        String t = s.substring(s.length() - 4);
        try {
            int h = Integer.parseInt(t.substring(0, 2));
            int m = Integer.parseInt(t.substring(2));
            return h >= 24 ? LocalTime.MAX : LocalTime.of(h, m);
        } catch (RuntimeException e) {
            return null;
        }
    }

    /**
     * 인천공항 여객편 운항현황(다국어)의 출발 조회(getPassengerDeparturesOdp). 오늘 하루치 전체를 시각 순으로.
     * 실패하면 빈 목록. 요청·응답 항목은 활용가이드
     * (OpenAPI활용가이드_인천국제공항공사[여객기 운항 현황 조회 서비스(다국어)])를 따른다.
     */
    private Fetched fetch(String lang) {
        if (serviceKey.isBlank()) {
            log.warn("airport.service-key가 없어 출발편을 받지 않고 넣어 둔 목록을 씁니다.");
            return new Fetched(List.of(), false);
        }
        // 하루치(0000~2400)를 한 번에 달라고 하면 응답이 25초를 넘기기 일쑤라 2시간씩 12조각으로 나눠 받는다.
        // 한꺼번에 부르면 공공데이터 서버가 느려져 같이 시간 초과가 나므로 0시부터 차례로 하나씩 받는다.
        List<Integer> hours = new ArrayList<>();
        for (int h = 0; h < 24; h += WINDOW_HOURS) {
            hours.add(h);
        }
        List<Map<String, Departure>> parts = new ArrayList<>();
        List<java.util.concurrent.Future<Boolean>> results = new ArrayList<>();
        java.util.concurrent.Semaphore slots = new java.util.concurrent.Semaphore(PARALLEL_WINDOWS);
        try (var pool = java.util.concurrent.Executors.newVirtualThreadPerTaskExecutor()) {
            for (int h : hours) {
                Map<String, Departure> part = new LinkedHashMap<>();
                parts.add(part);
                results.add(pool.submit(() -> {
                    slots.acquire();
                    try {
                        return fetchWindow(lang, h, Math.min(24, h + WINDOW_HOURS), part);
                    } finally {
                        slots.release();
                    }
                }));
            }
        }
        Map<String, Departure> byId = new LinkedHashMap<>();
        int ok = 0;
        int failed = 0;
        for (int i = 0; i < parts.size(); i++) {
            boolean got;
            try {
                got = results.get(i).get();
            } catch (Exception e) {
                got = false;
            }
            // 답이 안 온 조각은 받을 때까지 다시 받는다(최대 4번 더, 1초 쉬고).
            for (int attempt = 0; !got && attempt < WINDOW_RETRIES; attempt++) {
                int h = hours.get(i);
                parts.get(i).clear();
                try {
                    Thread.sleep(1000);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    break;
                }
                got = fetchWindow(lang, h, Math.min(24, h + WINDOW_HOURS), parts.get(i));
            }
            if (got) {
                ok++;
                parts.get(i).forEach(byId::putIfAbsent);
            } else {
                failed++;
            }
        }
        if (ok == 0) {
            return new Fetched(List.of(), false);
        }
        List<Departure> list = new ArrayList<>(byId.values());
        list.sort(java.util.Comparator.comparing(Departure::departAt));
        log.info("인천공항 오늘 출발편 {}편을 받았습니다 (언어 {}{}).", list.size(), lang,
                failed == 0 ? ", 하루 전체" : ", 못 받은 시간대 " + failed + "곳은 2분 뒤 다시");
        return new Fetched(list, failed == 0);
    }

    /** 한 번에 받는 시간 폭(시간). */
    private static final int WINDOW_HOURS = 2;

    /** 동시에 부르는 시간대 수. */
    private static final int PARALLEL_WINDOWS = 1;

    /** 답이 안 온 시간대를 다시 받아 보는 횟수. 공공데이터 서버가 가끔 한 번씩 답을 늦게 준다. */
    private static final int WINDOW_RETRIES = 4;

    /** [fromHour]시~[toHour]시 출발편을 받아 [byId]에 더한다. 받았으면 true. */
    private boolean fetchWindow(String lang, int fromHour, int toHour, Map<String, Departure> byId) {
        try {
            String url = URL + "?serviceKey=" + URLEncoder.encode(serviceKey, StandardCharsets.UTF_8)
                    + String.format("&from_time=%02d00&to_time=%02d00", fromHour, toHour)
                    + "&lang=" + lang + "&type=json";
            JsonNode root = restClient.get().uri(URI.create(url)).retrieve().body(JsonNode.class);
            if (root == null) {
                return false;
            }
            JsonNode header = root.path("response").path("header");
            if (!"00".equals(header.path("resultCode").asString(""))) {
                log.warn("인천공항 출발편 호출 실패 (언어 {}, {}~{}시): {} {}", lang, fromHour, toHour,
                        header.path("resultCode").asString(""), header.path("resultMsg").asString(""));
                return false;
            }
            // 공공데이터포털 API는 items가 배열이거나 {item: [...]} 모양이다.
            JsonNode items = root.path("response").path("body").path("items");
            if (items.has("item")) {
                items = items.path("item");
            }
            // 같은 편이 여러 번 나오므로 편명으로 한 번만 담는다.
            for (JsonNode f : items.isArray() ? items : List.<JsonNode>of()) {
                String id = f.path("flightId").asString("").strip();
                // "오사카/ 간사이"처럼 빗금 옆에 띄어쓰기가 섞여 오는 이름을 고른다.
                String dest = f.path("airport").asString("").strip().replaceAll("\\s*/\\s*", "/");
                LocalTime scheduled = hhmm(f.path("scheduleDateTime").asString("").strip());
                // 결항된 편은 쓰지 않는다(운항상태 remark).
                String remark = f.path("remark").asString("").strip();
                if (id.isEmpty() || dest.isEmpty() || scheduled == null || remark.equals("결항")) {
                    continue;
                }
                // 공동운항 편명(codeshare = Slave)은 다른 항공사가 실제로 띄우는 편이다.
                // 셀프 체크인은 실제 운항 항공사로 하므로 운항 편(Master)만 쓴다.
                if ("Slave".equalsIgnoreCase(f.path("codeshare").asString("").strip())) {
                    continue;
                }
                // 지연되면 바뀐 시각(estimatedDateTime)으로 지났는지 보고, 화면에도 바뀐 시각을 보여 준다.
                // (예정 시각을 보여 주면 이미 떠난 편처럼 보인다.)
                LocalTime estimated = hhmm(f.path("estimatedDateTime").asString("").strip());
                LocalTime departAt = estimated != null && estimated.isAfter(scheduled) ? estimated : scheduled;
                Flight flight = new Flight(
                        id, f.path("airline").asString("").strip(), dest,
                        String.format("%02d:%02d", departAt.getHour(), departAt.getMinute()),
                        f.path("gatenumber").asString("").strip(),
                        terminal(f.path("terminalId").asString("").strip()), "incheon");
                byId.putIfAbsent(id, new Departure(flight, departAt));
            }
            return true;
        } catch (Exception e) {
            // 인증키가 이 API에 등록되지 않았으면 403(Forbidden)이 온다.
            log.warn("인천공항 출발편 호출 실패 (언어 {}, {}~{}시): {}", lang, fromHour, toHour, e.toString());
            return false;
        }
    }
}
