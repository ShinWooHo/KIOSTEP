package com.example.kiostep.mission.service;

import com.example.kiostep.credit.service.CreditService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.mission.client.OllamaClient;
import com.example.kiostep.mission.domain.GeneratedMission;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import com.example.kiostep.mission.repository.GeneratedMissionRepository;
import com.example.kiostep.train.domain.TrainStation;
import com.example.kiostep.train.dto.TrainResponse;
import com.example.kiostep.train.repository.TrainStationRepository;
import com.example.kiostep.train.service.TrainService;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.ThreadLocalRandom;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/**
 * F-MS03 기차 미션 만들기. 카페 미션과 같은 방식이다.
 *
 * 정답(도착역, 날짜, 인원, 열차 종류, 출발 시각)은 서버가 무작위로 뽑는다.
 * AI에게는 기차를 타러 오게 된 '상황' 한 문장만 맡긴다.
 * 지시문과 한 줄 글은 정답에서 그대로 만들기 때문에, 화면의 지시문과 채점 기준이 어긋나지 않는다.
 * 출발역과 도착역은 [ROUTES]에서 함께 고른다. 날마다 오전 11시 전에도 빠른 열차(KTX)가 다니는 구간이다.
 * 타야 할 열차는 저장해 둔 실제 시간표에서 하나를 골라 "몇 시 몇 분에 떠나는 빠른/보통 열차"로 낸다.
 * 앱의 열차 목록도 같은 시간표를 보여 주므로 그 열차가 목록에 그대로 있다.
 * 시간표가 없을 때(가져오기 전)만 예전처럼 어려움 단계에 "빠른 열차, 몇 시 전" 조건을 건다.
 * 만든 미션은 정답과 함께 남겨 두어, 크레딧이 걸린 오늘의 미션을 서버가 다시 채점할 수 있게 한다(F-CR02).
 */
@Service
@RequiredArgsConstructor
public class TrainMissionGenerator {

    /** 출발역에서 도착역까지 한 구간. */
    public record Route(String departure, String arrival) {}

    /**
     * 미션 구간 후보. 출발역은 앱이 연습에서 '지금 계신 곳'으로 쓰는 역(서울·용산·수원·대전·동대구·부산)이고,
     * 저장해 둔 시간표에서 날마다 오전 11시 전에도 빠른 열차가 다니는 구간만 넣었다.
     * 서울↔용산, 수원↔서울처럼 너무 가까운 구간은 뺐다.
     */
    public static final List<Route> ROUTES = List.of(
            new Route("서울", "수원"), new Route("서울", "대전"), new Route("서울", "동대구"),
            new Route("서울", "부산"), new Route("서울", "광주송정"), new Route("서울", "강릉"),
            new Route("용산", "광주송정"),
            new Route("수원", "대전"), new Route("수원", "동대구"), new Route("수원", "부산"),
            new Route("대전", "서울"), new Route("대전", "동대구"), new Route("대전", "부산"),
            new Route("동대구", "서울"), new Route("동대구", "대전"), new Route("동대구", "부산"),
            new Route("부산", "서울"), new Route("부산", "대전"), new Route("부산", "동대구"));

    /** 소재: (AI에게 줄 낱말, AI가 실패했을 때 쓸 상황 문장) */
    private record Theme(String topic, String situation) {}

    /** 함께 가는 사람. 상황 소재도 사람에 맞춰 고른다(혼자 가는데 '부부 여행'이 되지 않게). */
    private record Party(int adults, int children, int seniors, List<Theme> themes) {}

    private static final Party ALONE = new Party(1, 0, 0, List.of(
            new Theme("고향 친구를 만나러 가는 길", "고향 친구를 만나러 가요."),
            new Theme("큰 병원에 검진을 받으러 가는 길", "큰 병원에 검진을 받으러 가요."),
            new Theme("아들네 집에 다니러 가는 길", "아들네 집에 다니러 가요."),
            new Theme("동창회에 가는 길", "동창회에 가는 길이에요.")));

    private static final List<Party> GROUPS = List.of(
            new Party(0, 0, 2, List.of(
                    new Theme("부부가 함께 가는 여행", "부부가 같이 바람 쐬러 가요."),
                    new Theme("부부가 함께 친척 잔치에 가는 길", "부부가 같이 친척 잔치에 가요."))),
            new Party(1, 1, 0, List.of(
                    new Theme("손주와 함께 가는 나들이", "손주와 같이 나들이를 가요."),
                    new Theme("손주를 집에 데려다주는 길", "손주를 집에 데려다주러 가요."))),
            new Party(2, 0, 0, List.of(
                    new Theme("오랜 친구와 함께 가는 여행", "오랜 친구와 같이 여행을 가요."),
                    new Theme("딸과 함께 가는 나들이", "딸과 같이 나들이를 가요."))),
            new Party(1, 0, 1, List.of(
                    new Theme("아들과 함께 병원에 가는 길", "아들과 같이 병원에 가요."),
                    new Theme("며느리와 함께 친척 집에 가는 길", "며느리와 같이 친척 집에 가요."))));

    /** 상황 문장에 들어가면 표 내용과 헷갈릴 수 있는 말. */
    private static final List<String> BANNED = List.of(
            "서울", "용산", "수원", "대전", "대구", "부산", "광주", "송정", "강릉",
            "오늘", "내일", "모레", "주말", "아침", "오전", "오후", "점심", "저녁", "새벽",
            "열차", "기차표", "승차권", "어른", "어린이", "경로", "둘이", "셋이");

    /** 혼자 가는 표일 때 상황 문장에 들어가면 안 되는 말. */
    private static final List<String> BANNED_ALONE = List.of("같이", "함께", "부부", "손주", "가족", "모두");

    private final OllamaClient ollamaClient;
    private final GeneratedMissionRepository generatedMissionRepository;
    private final MemberRepository memberRepository;
    private final CreditService creditService;
    private final TrainService trainService;
    private final TrainStationRepository trainStationRepository;

    private enum Level {
        EASY("easy", null),
        NORMAL("normal", 240),
        HARD("hard", 300);

        final String code;
        final Integer timeLimitSec;

        Level(String code, Integer timeLimitSec) {
            this.code = code;
            this.timeLimitSec = timeLimitSec;
        }
    }

    /** 로그인 없이 받는, 크레딧이 걸리지 않은 기차 미션. */
    public GeneratedMissionResponse generateTrain() {
        return generateTrain(null, false);
    }

    /**
     * 기차 미션 하나를 만든다. AI 답을 기다리는 동안 DB 연결을 잡고 있지 않도록 트랜잭션으로 묶지 않는다.
     *
     * @param memberId 미션을 받는 회원. 로그인 없이 받으면 null
     * @param daily    오늘의 미션으로 받는 것인지. 회원이 받은 오늘의 미션만 크레딧을 준다
     */
    public GeneratedMissionResponse generateTrain(Long memberId, boolean daily) {
        Member member = memberId == null ? null
                : memberRepository.findById(memberId)
                        .orElseThrow(() -> new IllegalArgumentException("없는 회원입니다: " + memberId));
        ThreadLocalRandom random = ThreadLocalRandom.current();
        Level level = Level.values()[random.nextInt(Level.values().length)];

        // 쉬움: 내일 어른 1명. 보통: 여러 사람, 내일 또는 모레. 어려움: 거기에 빠른 열차와 출발 시각까지.
        Route route = ROUTES.get(random.nextInt(ROUTES.size()));
        String departure = route.departure();
        String arrival = route.arrival();
        Party party = switch (level) {
            case EASY -> ALONE;
            case NORMAL -> GROUPS.get(random.nextInt(GROUPS.size()));
            case HARD -> random.nextInt(GROUPS.size() + 1) == 0
                    ? ALONE : GROUPS.get(random.nextInt(GROUPS.size()));
        };
        int dayOffset = level == Level.EASY ? 1 : 1 + random.nextInt(2);

        // 실제 시간표에서 탈 열차를 고른다. 고르면 종류와 떠나는 시각이 정답에 들어간다.
        Optional<TrainResponse> train = pickTrain(route, LocalDate.now().plusDays(dayOffset),
                party.adults() + party.children() + party.seniors(), random);
        String departTime = train.map(TrainResponse::departTime).orElse(null);
        // 시간표가 없으면 예전처럼 어려움 단계에만 빠른 열차와 "몇 시 전" 조건을 건다.
        String kind = train.map(t -> isFast(t) ? "fast" : "normal")
                .orElse(level == Level.HARD ? "fast" : null);
        Integer departBeforeHour = train.isEmpty() && level == Level.HARD
                ? (random.nextBoolean() ? 11 : 12) : null;
        boolean fast = "fast".equals(kind);
        String kindLabel = kind == null ? null : (fast ? "빠른 열차" : "보통 열차");

        String when = dayOffset == 1 ? "내일" : "모레";
        String people = peopleText(party);
        String hour = departBeforeHour == null ? null : hourText(departBeforeHour);
        String leaves = departTime == null ? null : timeText(departTime);

        // 지시문과 한 줄 글. 정답에서 그대로 만든다.
        StringBuilder goal = new StringBuilder(when + " " + departure + "에서 " + arrival + " 가는 ");
        if (leaves != null) {
            goal.append(leaves).append("에 떠나는 ");
        }
        if (hour != null) {
            goal.append(hour).append(" 전에 떠나는 ");
        }
        goal.append(kindLabel == null ? "기차표를 " : kindLabel + " 표를 ")
                .append(people).append("으로 사세요.");

        List<String> texts = new ArrayList<>();
        texts.add(departure + "에서 " + arrival + " 가는 표");
        texts.add(when + " 출발");
        texts.add(people);
        if (kindLabel != null) {
            texts.add(kindLabel);
        }
        if (leaves != null) {
            texts.add(leaves + " 출발");
        }
        if (hour != null) {
            texts.add(hour + " 전에 출발");
        }

        List<String> hints = new ArrayList<>();
        hints.add("처음 화면에서 지금 계신 곳이 " + departure + "역인지 보고 \"승차권 사기\"를 누르세요.");
        hints.add(dayOffset == 1
                ? "날짜 화면에서 \"내일\"을 누르세요."
                : "모레는 날짜 화면의 달력에서 날짜를 눌러 고르세요.");
        if (party != ALONE) {
            hints.add("인원 화면은 처음에 어른 1명이에요. 사람 수를 미션에 맞게 바꾸세요.");
        }
        if (kindLabel != null) {
            hints.add("열차 종류에서 \"" + kindLabel + "\"를 고르세요.");
        }
        if (leaves != null) {
            hints.add("열차 목록에서 " + leaves + "에 떠나는 열차를 찾으세요. 안 보이면 \"다음 열차\"를 누르세요.");
        }
        if (hour != null) {
            hints.add("열차 목록에서 출발 시각을 보고 " + hour + " 전 열차를 고르세요.");
        }

        String title = when + " " + departure + "에서 " + arrival
                + (kindLabel == null ? " 가는 표" : " 가는 " + kindLabel);

        Theme theme = party.themes().get(random.nextInt(party.themes().size()));
        // AI 문장이 기준에 안 맞으면 한 번 더 물어보고, 그래도 안 되면 정해 둔 문장을 쓴다.
        boolean alone = party == ALONE;
        Optional<String> written = askAi(theme, alone).or(() -> askAi(theme, alone));
        String situation = written.orElse(theme.situation());

        String id = "ai-train-" + System.currentTimeMillis() / 1000 + random.nextInt(10, 100);
        // 회원이 받은 오늘의 미션만 크레딧이 걸린다.
        boolean rewarded = daily && member != null;
        generatedMissionRepository.save(GeneratedMission.train(
                id, member, level.timeLimitSec,
                new GeneratedMission.TrainAnswer(
                        arrival, dayOffset, party.adults(), party.children(), party.seniors(),
                        kind, departBeforeHour, departure, departTime),
                rewarded));
        return new GeneratedMissionResponse(
                id, "train", null, null, title, situation, goal.toString(),
                level.code, level.timeLimitSec, hints, null, List.of(), written.isPresent(),
                rewarded ? creditService.dailyMissionCredit() : 0,
                new GeneratedMissionResponse.Train(
                        arrival, dayOffset, party.adults(), party.children(), party.seniors(),
                        kind, departBeforeHour, texts, departure, departTime));
    }

    /** 빠른 열차(KTX 계열)인지. 앱이 열차 종류를 나누는 기준과 같다. */
    private static boolean isFast(TrainResponse train) {
        return train.type().startsWith("KTX");
    }

    /**
     * 그날 그 구간의 시간표에서 미션으로 낼 열차 하나를 고른다.
     * 자리가 사람 수만큼 남아 있고 아침 6시부터 밤 9시 전에 떠나는 열차만 본다.
     * 빠른 열차와 보통 열차가 다 있으면 반반으로 고른다(빠른 열차가 훨씬 많아 그냥 뽑으면 한쪽만 나온다).
     * 저장해 둔 시간표가 없으면 빈 값.
     */
    private Optional<TrainResponse> pickTrain(Route route, LocalDate date, int people,
                                              ThreadLocalRandom random) {
        Optional<TrainStation> from = trainStationRepository.findFirstByNameAndMajorTrue(route.departure());
        Optional<TrainStation> to = trainStationRepository.findFirstByNameAndMajorTrue(route.arrival());
        if (from.isEmpty() || to.isEmpty()) {
            return Optional.empty();
        }
        List<TrainResponse> trains = trainService.getSchedules(from.get().getId(), to.get().getId(), date)
                .stream()
                .filter(t -> t.seatsLeft() >= people)
                .filter(t -> {
                    int h = Integer.parseInt(t.departTime().substring(0, 2));
                    return h >= 6 && h < 21;
                })
                .toList();
        List<TrainResponse> fastTrains = trains.stream().filter(TrainMissionGenerator::isFast).toList();
        List<TrainResponse> normalTrains = trains.stream().filter(t -> !isFast(t)).toList();
        if (fastTrains.isEmpty() && normalTrains.isEmpty()) {
            return Optional.empty();
        }
        List<TrainResponse> pool = fastTrains.isEmpty() ? normalTrains
                : normalTrains.isEmpty() ? fastTrains
                : (random.nextBoolean() ? fastTrains : normalTrains);
        return Optional.of(pool.get(random.nextInt(pool.size())));
    }

    /** 예: "경로 2명", "어른 1명 · 어린이 1명" (앱의 인원 표시와 같은 차례) */
    static String peopleText(int adults, int children, int seniors) {
        List<String> parts = new ArrayList<>();
        if (seniors > 0) {
            parts.add("경로 " + seniors + "명");
        }
        if (adults > 0) {
            parts.add("어른 " + adults + "명");
        }
        if (children > 0) {
            parts.add("어린이 " + children + "명");
        }
        return String.join(" · ", parts);
    }

    private static String peopleText(Party p) {
        return peopleText(p.adults(), p.children(), p.seniors());
    }

    /** 예: "09:12" → "오전 9시 12분", "12:00" → "낮 12시", "14:05" → "오후 2시 5분" */
    public static String timeText(String hhmm) {
        int hour = Integer.parseInt(hhmm.substring(0, 2));
        int minute = Integer.parseInt(hhmm.substring(3, 5));
        return hourText(hour) + (minute == 0 ? "" : " " + minute + "분");
    }

    /** 예: 11 → "오전 11시", 12 → "낮 12시" */
    static String hourText(int hour) {
        return hour < 12 ? "오전 " + hour + "시" : (hour == 12 ? "낮 12시" : "오후 " + (hour - 12) + "시");
    }

    /** AI에게 기차를 타러 오게 된 상황 한 문장을 받는다. 쓸 수 없는 답이면 빈 값. */
    private Optional<String> askAi(Theme theme, boolean alone) {
        String prompt = """
                어르신이 기차를 타러 역에 온 사정을 한 문장으로 써라.
                소재: %s

                조건:
                - 20자 안팎의 짧은 한 문장. "~요."로 끝낸다.
                - 누구와, 왜 가는지만 쓴다. 어디로 가는지(역·도시 이름), 날짜, 시각, 숫자는 쓰지 않는다.
                - 꾸미는 말을 줄이고 담백하게 쓴다.

                좋은 예:
                {"situation": "고향 친구를 만나러 가요."}
                {"situation": "손주와 같이 나들이를 가요."}
                {"situation": "부부가 같이 바람 쐬러 가요."}

                JSON 하나만 출력한다: {"situation": "..."}
                """.formatted(theme.topic());

        return ollamaClient.chatJson(prompt).flatMap(answer -> {
            String situation = answer.path("situation").asString("").strip();
            if (situation.endsWith("요")) {
                situation = situation + ".";
            }
            // 짧고, "~요."로 끝나는 한 문장만 받는다.
            boolean oneCleanSentence = situation.length() >= 6 && situation.length() <= 30
                    && situation.endsWith("요.")
                    && situation.indexOf('.') == situation.length() - 1
                    && situation.chars().noneMatch(c -> "?!,…~\"'\n".indexOf(c) >= 0)
                    && situation.chars().noneMatch(Character::isDigit)
                    && situation.chars().allMatch(c -> c == ' ' || c == '.' || (c >= 0xAC00 && c <= 0xD7A3));
            String checked = situation;
            boolean confusing = BANNED.stream().anyMatch(checked::contains)
                    || (alone && BANNED_ALONE.stream().anyMatch(checked::contains));
            return oneCleanSentence && !confusing ? Optional.of(checked) : Optional.empty();
        });
    }
}