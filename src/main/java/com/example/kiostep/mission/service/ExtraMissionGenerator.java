package com.example.kiostep.mission.service;

import com.example.kiostep.airport.AirportService;
import com.example.kiostep.cinema.CinemaService;
import com.example.kiostep.cinema.CinemaSchedule;
import com.example.kiostep.credit.service.CreditService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.mission.domain.GeneratedMission;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import com.example.kiostep.mission.repository.GeneratedMissionRepository;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

/**
 * F-MS03 패스트푸드·영화관·공항 미션 만들기.
 *
 * 세 업종 모두 정답을 서버가 무작위로 뽑고, 지시문과 한 줄 글은 정답에서 그대로 만든다.
 * 정답은 "값|값|값" 한 줄 글로 남겨 두고, 앱이 보낸 '한 일'과 글자 그대로 견줘 크레딧을 준다(F-CR02).
 * - 패스트푸드: 가게|매장·포장|버거|세트 여부|사이드|음료|결제 수단  (세트가 이 업종의 특징이다)
 * - 영화관: 영화 제목|상영 시각|일반|청소년|경로|결제 수단    (상영작은 KOBIS 공공데이터)
 * - 공항: 편명|좌석 위치|부칠 짐 수|본인 확인 방법           (출발편은 인천공항 공공데이터)
 * 앱의 메뉴(lib/data/extra_missions.dart)와 번호·이름이 같아야 한다.
 */
@Service
@RequiredArgsConstructor
public class ExtraMissionGenerator {

    public static final String FASTFOOD = "fastfood";
    public static final String CINEMA = "cinema";
    public static final String AIRPORT = "airport";

    private record Item(String id, String name) {}

    private record Brand(String id, String name, List<Item> burgers) {}

    private static final List<Brand> BRANDS = List.of(
            new Brand("burgerking", "버거킹", List.of(
                    new Item("whopper", "와퍼"),
                    new Item("cheese-whopper", "치즈와퍼"),
                    new Item("bulgogi-whopper", "불고기와퍼"),
                    new Item("whopper-jr", "와퍼주니어"),
                    new Item("cheese-whopper-jr", "치즈와퍼주니어"),
                    new Item("quattro-cheese-whopper", "콰트로치즈와퍼"),
                    new Item("shrimp-whopper", "통새우와퍼"),
                    new Item("monster-whopper", "몬스터와퍼"),
                    new Item("garlic-bulgogi-whopper", "갈릭불고기와퍼"),
                    new Item("long-chicken", "롱치킨버거"),
                    new Item("shrimp-burger", "슈림프버거"),
                    new Item("bulgogi", "불고기버거"),
                    new Item("cheeseburger", "치즈버거"))),
            new Brand("mcdonalds", "맥도날드", List.of(
                    new Item("bigmac", "빅맥"),
                    new Item("shanghai", "맥스파이시 상하이 버거"),
                    new Item("bulgogi", "불고기 버거"),
                    new Item("qpc", "쿼터파운더 치즈"),
                    new Item("double-qpc", "더블 쿼터파운더 치즈"),
                    new Item("burger-1955", "1955 버거"),
                    new Item("mccrispy", "맥크리스피 클래식 버거"),
                    new Item("mcchicken", "맥치킨"),
                    new Item("shrimp-beef", "슈비 버거"),
                    new Item("shrimp", "슈슈 버거"),
                    new Item("bacon-tomato", "베이컨 토마토 디럭스"),
                    new Item("cheeseburger", "치즈버거"),
                    new Item("double-bulgogi", "더블 불고기 버거"))),
            new Brand("lotteria", "롯데리아", List.of(
                    new Item("bulgogi", "불고기버거"),
                    new Item("shrimp", "새우버거"),
                    new Item("hanwoo", "한우불고기버거"),
                    new Item("teri", "데리버거"),
                    new Item("chicken", "치킨버거"),
                    new Item("classic-cheese", "클래식치즈버거"),
                    new Item("mozzarella", "모짜렐라 인 더 버거"),
                    new Item("hot-crispy", "핫크리스피치킨버거"),
                    new Item("square-shrimp", "리아 사각새우 더블"),
                    new Item("trex", "티렉스버거"),
                    new Item("double-x2", "더블X2 버거"),
                    new Item("miracle", "리아 미라클버거"),
                    new Item("bibim-rice", "전주비빔라이스버거"))));

    /** 세트의 사이드와 음료. 맨 앞이 세트에 처음부터 들어 있는 것이다. */
    private static final List<Item> SIDES = List.of(
            new Item("fries", "감자튀김"), new Item("cheesesticks", "치즈스틱"), new Item("nuggets", "너겟"));
    private static final List<Item> DRINKS = List.of(
            new Item("cola", "콜라"), new Item("cider", "사이다"), new Item("zero", "제로콜라"),
            new Item("coffee", "아메리카노"));

    private final GeneratedMissionRepository generatedMissionRepository;
    private final MemberRepository memberRepository;
    private final CreditService creditService;
    private final CinemaService cinemaService;
    private final AirportService airportService;

    public GeneratedMissionResponse generateFastfood(Long memberId, boolean daily) {
        ThreadLocalRandom random = ThreadLocalRandom.current();
        Brand brand = BRANDS.get(random.nextInt(BRANDS.size()));
        Item burger = brand.burgers().get(random.nextInt(brand.burgers().size()));
        boolean takeOut = random.nextBoolean();
        int level = random.nextInt(3); // 0 쉬움: 단품, 1 보통: 세트 그대로, 2 어려움: 사이드·음료 변경
        boolean set = level > 0;
        Item side = !set ? null : level == 1 ? SIDES.get(0) : SIDES.get(1 + random.nextInt(SIDES.size() - 1));
        Item drink = !set ? null : level == 1 ? DRINKS.get(0) : DRINKS.get(1 + random.nextInt(DRINKS.size() - 1));
        String where = takeOut ? "포장해 가세요." : "매장에서 드세요.";
        // 마지막 결제 화면에서 무엇으로 낼지(카드 결제 / 휴대폰 결제 / 쿠폰 사용).
        MissionPay pay = MissionPay.pick(random);

        String goal;
        List<String> texts = new ArrayList<>();
        List<String> hints = new ArrayList<>();
        hints.add(takeOut ? "처음에 \"포장\"을 고르세요." : "처음에 \"매장에서 식사\"를 고르세요.");
        if (!set) {
            goal = burger.name() + " 단품 1개를 " + where;
            texts.add(burger.name() + " 단품 1개");
            hints.add("버거를 누른 뒤 \"단품\"을 고르세요. 세트를 고르면 값이 달라져요.");
        } else if (level == 1) {
            goal = burger.name() + " 세트 1개를 " + where;
            texts.add(burger.name() + " 세트 1개");
            texts.add("사이드와 음료는 그대로(" + side.name() + ", " + drink.name() + ")");
            hints.add("버거를 누른 뒤 \"세트\"를 고르고, 사이드와 음료는 바꾸지 마세요.");
        } else {
            goal = burger.name() + " 세트 1개를 사이드는 " + side.name() + ", 음료는 " + drink.name()
                    + (hasFinalConsonant(drink.name()) ? "으로" : "로") + " 바꿔서 " + where;
            texts.add(burger.name() + " 세트 1개");
            texts.add("사이드 바꾸기 → " + side.name());
            texts.add("음료 바꾸기 → " + drink.name());
            hints.add("세트를 고르면 사이드와 음료를 바꾸는 화면이 나와요.");
        }
        texts.add(takeOut ? "포장해 가세요" : "매장에서 드세요");
        goal = goal + " " + pay.sentence();
        texts.add(pay.text());
        hints.add(pay.hint());

        String answer = String.join("|", brand.id(), takeOut ? "TAKE_OUT" : "DINE_IN", burger.id(),
                set ? "1" : "0", set ? side.id() : "-", set ? drink.id() : "-", pay.code);
        Map<String, Object> spec = new LinkedHashMap<>();
        spec.put("brand", brand.id());
        spec.put("dining", takeOut ? "TAKE_OUT" : "DINE_IN");
        spec.put("burger", burger.id());
        spec.put("set", set);
        spec.put("side", set ? side.id() : null);
        spec.put("drink", set ? drink.id() : null);
        spec.put("pay", pay.code);

        String title = burger.name() + (set ? " 세트" : " 단품") + (takeOut ? " 포장" : " 매장");
        return save(FASTFOOD, memberId, daily, title, brand.name() + "에 점심을 먹으러 왔어요.", goal,
                level, new Integer[] {null, 180, 240}[level], hints, answer, spec, texts);
    }

    public GeneratedMissionResponse generateCinema(Long memberId, boolean daily) {
        ThreadLocalRandom random = ThreadLocalRandom.current();
        var choices = cinemaService.schedule().missionChoices();
        if (choices.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
                    "저장된 영화가 없어 미션을 만들 수 없습니다. 영화 수집 후 다시 시도해 주세요.");
        }
        CinemaSchedule.Choice choice = choices.get(random.nextInt(choices.size()));
        CinemaSchedule.Film movie = choice.film();
        CinemaSchedule.Screening screening = choice.screening();
        String time = screening.time();
        int level = random.nextInt(3);
        // 쉬움: 일반 1명. 보통: 경로 2명(경로 우대 요금 고르기). 어려움: 일반 1명과 청소년 1명.
        int adults = level == 1 ? 0 : 1;
        int teens = level == 2 ? 1 : 0;
        int seniors = level == 1 ? 2 : 0;
        String people = peopleText(adults, teens, seniors);

        int totalPrice = screening.total(adults, teens, seniors);
        // 마지막 결제 화면에서 무엇으로 낼지(카드 결제 / 휴대폰 결제).
        MissionPay pay = MissionPay.pickCardOrPhone(random);
        String goal = "'" + movie.title() + "' " + timeText(time) + " 상영을 " + people + "으로 예매하세요. "
                + pay.sentence();
        List<String> texts = List.of("'" + movie.title() + "' 보기", timeText(time) + " 상영", people,
                "자리 " + (adults + teens + seniors) + "개 고르기", pay.text());
        List<String> hints = new ArrayList<>();
        hints.add("영화를 고른 뒤 상영 시각을 누르세요.");
        if (seniors > 0) {
            hints.add("인원 화면에서 일반이 아니라 \"경로\"를 올리세요. 값이 싸져요.");
        }
        hints.add("자리는 사람 수만큼 눌러야 다음으로 갈 수 있어요. 회색 자리는 이미 팔린 자리예요.");
        hints.add("결제 전에 총액이 " + String.format(java.util.Locale.KOREA, "%,d원", totalPrice) + "인지 확인하세요.");
        hints.add(pay.hint());

        String answer = String.join("|", movie.title(), time,
                String.valueOf(adults), String.valueOf(teens), String.valueOf(seniors), pay.code);
        Map<String, Object> spec = new LinkedHashMap<>();
        spec.put("movie", movie.title());
        spec.put("time", time);
        spec.put("showDate", movie.showDate());
        spec.put("hall", movie.hall());
        spec.put("totalPrice", totalPrice);
        spec.put("adults", adults);
        spec.put("teens", teens);
        spec.put("seniors", seniors);
        spec.put("pay", pay.code);

        return save(CINEMA, memberId, daily, "'" + movie.title() + "' 예매",
                seniors > 0 ? "부부가 같이 영화를 보러 왔어요." : teens > 0 ? "손주와 영화를 보러 왔어요." : "혼자 영화를 보러 왔어요.",
                goal, level, new Integer[] {null, 240, 300}[level], hints, answer, spec, texts);
    }

    public GeneratedMissionResponse generateAirport(Long memberId, boolean daily) {
        ThreadLocalRandom random = ThreadLocalRandom.current();
        List<AirportService.Flight> flights = roomyFlights(airportService.getMissionFlights(), LocalTime.now());
        AirportService.Flight flight = flights.get(random.nextInt(flights.size()));
        int level = random.nextInt(3);
        // 쉬움: 편만 찾아 체크인. 보통: 부칠 짐 1개. 어려움: 창가 또는 통로 자리와 짐.
        String seat = level < 2 ? null : (random.nextBoolean() ? "window" : "aisle");
        int bags = level == 0 ? 0 : 1 + (level == 2 ? random.nextInt(2) : 0);
        String seatName = seat == null ? null : seat.equals("window") ? "창가 자리" : "통로 자리";

        // 항공사 이름을 먼저 알려 준다. 편명(KE651)만으로는 어느 항공사 단추를 눌러야 할지 몰라
        // 항공사를 하나하나 다 열어 봐야 한다.
        String carrier = flight.airline().isBlank() ? "" : flight.airline() + " ";
        StringBuilder goal = new StringBuilder(
                flight.destination() + " 가는 " + carrier + flight.flightId() + "편을 체크인하세요.");
        List<String> texts = new ArrayList<>();
        if (!carrier.isEmpty()) texts.add(flight.airline() + " 단추 누르기");
        texts.add(flight.destination() + " 가는 " + carrier + flight.flightId() + "편");
        if (seatName != null) {
            goal.append(" 자리는 ").append(seatName).append("로 고르고,");
            texts.add(seatName + " 고르기");
        }
        goal.append(bags == 0 ? " 부칠 짐은 없어요." : " 부칠 짐은 " + bags + "개예요.");
        texts.add(bags == 0 ? "부칠 짐 없음" : "부칠 짐 " + bags + "개");
        List<String> hints = new ArrayList<>();
        String airline = flight.airline().isBlank() ? "타실 항공사" : flight.airline();
        // 본인 확인은 여권·예약번호·전자항공권 번호 가운데 하나. 번호는 미션마다 새로 만든다.
        String idMethod = ID_METHODS.get(random.nextInt(ID_METHODS.size()));
        String bookingRef = bookingRef(random);
        String eticketNo = eticketNo(flight.flightId(), random);
        goal.append(switch (idMethod) {
            case "booking" -> " 본인 확인은 예약번호로 하세요.";
            case "eticket" -> " 본인 확인은 전자항공권 번호로 하세요.";
            default -> " 본인 확인은 여권으로 하세요.";
        });
        texts.add(switch (idMethod) {
            case "booking" -> "예약번호로 본인 확인";
            case "eticket" -> "전자항공권 번호로 본인 확인";
            default -> "여권으로 본인 확인";
        });
        hints.add("처음 화면의 항공사 목록에서 " + airline + " 단추를 누르고, " + switch (idMethod) {
            case "booking" -> "\"예약번호로 찾기\"를 눌러 예약 확인증의 예약번호 6자리를 누르세요.";
            case "eticket" -> "\"전자항공권 번호\"를 눌러 예약 확인증의 번호 13자리를 누르세요.";
            default -> "여권을 올려놓으세요.";
        });
        hints.add("예약 항공편에서 " + flight.flightId() + "편을 누르세요.");
        if (seatName != null) {
            hints.add("자리는 자동으로 정해져요. 창가는 양쪽 끝(A, F), 통로는 가운데 길 옆(C, D)이에요.");
        }

        String answer = String.join("|", flight.flightId(), seat == null ? "-" : seat, String.valueOf(bags),
                idMethod);
        Map<String, Object> spec = new LinkedHashMap<>();
        spec.put("flightId", flight.flightId());
        spec.put("destination", flight.destination());
        spec.put("seat", seat);
        spec.put("bags", bags);
        spec.put("idMethod", idMethod);
        spec.put("bookingRef", bookingRef);
        spec.put("eticketNo", eticketNo);
        // 미션을 받은 뒤 그 편의 체크인이 끝나 목록에서 빠져도, 앱이 같은 편을 그대로 보여 줄 수 있게.
        spec.put("airline", flight.airline());
        spec.put("departTime", flight.departTime());
        spec.put("gate", flight.gate());
        spec.put("terminal", flight.terminal());
        spec.put("source", flight.source());

        return save(AIRPORT, memberId, daily, flight.destination() + "행 체크인",
                "비행기를 타러 공항에 왔어요.", goal.toString(), level,
                new Integer[] {null, 240, 300}[level], hints, answer, spec, texts);
    }

    /** 공항 본인 확인 방법: 여권 올려놓기, 예약번호로 찾기, 전자항공권 번호. 앱과 이름이 같아야 한다. */
    static final List<String> ID_METHODS = List.of("passport", "booking", "eticket");

    /** 예약번호에 쓰는 글자. 헷갈리는 O·0, I·1은 뺀다(앱의 AirportBooking과 같다). */
    private static final String REF_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

    /** 전자항공권 번호 앞 3자리(항공사 번호). 모르는 항공사면 아무 세 자리. */
    private static final Map<String, String> TICKET_PREFIX = Map.of(
            "KE", "180", "OZ", "988", "7C", "806", "LJ", "718",
            "TW", "722", "BX", "982", "RS", "761");

    /** 예약번호: 영문·숫자 6자리. */
    static String bookingRef(ThreadLocalRandom random) {
        StringBuilder ref = new StringBuilder();
        for (int i = 0; i < 6; i++) {
            ref.append(REF_CHARS.charAt(random.nextInt(REF_CHARS.length())));
        }
        return ref.toString();
    }

    /** 전자항공권 번호: 항공사 번호 3자리 + 숫자 10자리, 모두 13자리. */
    static String eticketNo(String flightId, ThreadLocalRandom random) {
        String code = flightId.length() >= 2 ? flightId.substring(0, 2) : "";
        StringBuilder no = new StringBuilder(
                TICKET_PREFIX.getOrDefault(code, String.valueOf(100 + random.nextInt(900))));
        for (int i = 0; i < 10; i++) {
            no.append(random.nextInt(10));
        }
        return no.toString();
    }

    /**
     * 미션으로 줄 출발편. 받은 미션을 조금 뒤에 해도 체크인이 끝나 있지 않게,
     * 출발까지 3시간 넘게 남은 편을 고른다. 그런 편이 없으면(저녁 늦게) 모든 편에서 고른다.
     * 넣어 둔 목록(builtin)은 시각과 상관없이 쓸 수 있어 모두 고른다.
     */
    static List<AirportService.Flight> roomyFlights(List<AirportService.Flight> flights, LocalTime now) {
        LocalTime from = now.plusHours(3);
        if (from.isBefore(now)) {
            return flights; // 밤 9시가 넘으면 남은 편이 적으니 그대로 쓴다
        }
        List<AirportService.Flight> roomy = flights.stream()
                .filter(f -> "builtin".equals(f.source()) || !LocalTime.parse(f.departTime()).isBefore(from))
                .toList();
        return roomy.isEmpty() ? flights : roomy;
    }

    /** 미션과 정답을 남기고 앱에 보낼 응답을 만든다. 회원이 받은 오늘의 미션만 크레딧이 걸린다. */
    private GeneratedMissionResponse save(String type, Long memberId, boolean daily, String title,
                                          String situation, String goal, int level, Integer timeLimitSec,
                                          List<String> hints, String answer, Map<String, Object> spec,
                                          List<String> texts) {
        Member member = memberId == null ? null
                : memberRepository.findById(memberId)
                        .orElseThrow(() -> new IllegalArgumentException("없는 회원입니다: " + memberId));
        ThreadLocalRandom random = ThreadLocalRandom.current();
        String id = "ai-" + type + "-" + System.currentTimeMillis() / 1000 + random.nextInt(10, 100);
        boolean rewarded = daily && member != null;
        generatedMissionRepository.save(
                GeneratedMission.extra(id, member, type, timeLimitSec, answer, rewarded));
        return new GeneratedMissionResponse(
                id, type, null, null, title, situation, goal,
                new String[] {"easy", "normal", "hard"}[level], timeLimitSec, hints, null, List.of(),
                false, rewarded ? creditService.dailyMissionCredit() : 0, null, null,
                new GeneratedMissionResponse.Extra(spec, texts));
    }

    /** 예: "일반 1명", "경로 2명", "일반 1명 · 청소년 1명" */
    static String peopleText(int adults, int teens, int seniors) {
        List<String> parts = new ArrayList<>();
        if (adults > 0) {
            parts.add("일반 " + adults + "명");
        }
        if (teens > 0) {
            parts.add("청소년 " + teens + "명");
        }
        if (seniors > 0) {
            parts.add("경로 " + seniors + "명");
        }
        return String.join(" · ", parts);
    }

    /** "15:20" → "오후 3시 20분" */
    static String timeText(String hhmm) {
        int h = Integer.parseInt(hhmm.substring(0, 2));
        int m = Integer.parseInt(hhmm.substring(3));
        String half = h < 12 ? "오전" : "오후";
        int hour = h % 12 == 0 ? 12 : h % 12;
        return half + " " + hour + "시" + (m == 0 ? "" : " " + m + "분");
    }

    private static boolean hasFinalConsonant(String word) {
        char last = word.charAt(word.length() - 1);
        return last >= 0xAC00 && last <= 0xD7A3 && (last - 0xAC00) % 28 != 0;
    }
}
