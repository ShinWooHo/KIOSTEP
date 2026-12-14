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
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.ThreadLocalRandom;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/**
 * F-MS03 기차 미션 만들기. 카페 미션과 같은 방식이다.
 *
 * 정답(도착역, 날짜, 인원, 열차 종류, 결제 수단)은 서버가 무작위로 뽑는다.
 * AI에게는 기차를 타러 오게 된 '상황' 한 문장만 맡긴다.
 * 지시문과 한 줄 글은 정답에서 그대로 만들기 때문에, 화면의 지시문과 채점 기준이 어긋나지 않는다.
 * 출발역과 도착역은 [ROUTES]에서 함께 고른다. 날마다 오전 11시 전에도 빠른 열차(KTX)가 다니는 구간이다.
 * 떠나는 시각은 미션마다 "낮 12시 전" 아니면 "낮 12시 이후" 둘 중 하나다([NOON_HOUR]).
 * 몇 시 몇 분 열차라고 정하지 않는다. 낮 12시 정각에 떠나는 열차는 "이후" 쪽이다.
 * 어느 쪽으로 낼지와 열차 종류는 저장해 둔 실제 시간표를 보고, 그날 그 구간에 그때 떠나며 자리가 남은
 * 열차가 있는 것으로만 정한다. 앱의 열차 목록도 같은 시간표를 보여 주므로 고를 열차가 목록에 꼭 있다.
 * 시간표가 없을 때(가져오기 전)는 전/이후를 반반으로 내고, 예전처럼 어려움 단계에만 "빠른 열차" 조건을 건다.
 * 마지막에 무엇으로 결제할지도 미션마다 정한다(카드 결제 / 휴대폰 결제 / 쿠폰 사용, {@link MissionPay}).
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

    /**
     * 기차 미션이 떠나는 때를 나누는 시(時). 미션은 "이 시각 전에 떠나는 열차"(11시 59분까지)이거나
     * "이 시각 이후에 떠나는 열차"(12시 정각부터)다.
     */
    public static final int NOON_HOUR = 12;

    /** 시간표를 보고 정한 것: 열차 종류("fast" | "normal")와 낮 12시 전인지. */
    private record Pick(String kind, boolean beforeNoon) {}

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
    private static final List<String> BANNED_ALONE = List.of(
            "같이", "함께", "부부", "손주", "손자", "손녀", "가족", "식구", "일행", "모두", "데리고", "모시고");

    /**
     * 혼자 가는 표인데 누구"하고"·"와"·"랑" 간다고 쓴 문장(예: "아들하고 병원에 가요.")을 걸러 낸다.
     * "아들네 집에 다니러 가요."처럼 사람이 나와도 같이 가지 않는 문장은 통과한다.
     */
    private static final java.util.regex.Pattern WITH_SOMEONE = java.util.regex.Pattern.compile(
            "(아들|딸|며느리|사위|친구|아내|남편|영감|할멈|동생|언니|누나|형|오빠|이웃|동창)(하고|이랑|랑|과|와) ");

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

        // 쉬움: 내일 어른 1명. 보통: 여러 사람, 내일 또는 모레. 어려움: 제한 시간이 더 길고 혼자일 수도 있다.
        Party party = switch (level) {
            case EASY -> ALONE;
            case NORMAL -> GROUPS.get(random.nextInt(GROUPS.size()));
            case HARD -> random.nextInt(GROUPS.size() + 1) == 0
                    ? ALONE : GROUPS.get(random.nextInt(GROUPS.size()));
        };
        int dayOffset = level == Level.EASY ? 1 : 1 + random.nextInt(2);
        LocalDate day = LocalDate.now().plusDays(dayOffset);
        int people = party.adults() + party.children() + party.seniors();

        // 구간을 무작위 차례로 보면서, 시간표에 미션으로 낼 수 있는 열차가 있는 첫 구간을 쓴다.
        // 낮 12시 전/이후와 열차 종류도 그런 열차가 있는 것으로 정한다.
        List<Route> routes = new ArrayList<>(ROUTES);
        Collections.shuffle(routes, random);
        Route route = routes.get(0);
        // 시간표가 없으면 전/이후를 반반으로 내고, 예전처럼 어려움 단계에만 빠른 열차 조건을 건다.
        String kind = level == Level.HARD ? "fast" : null;
        boolean beforeNoon = random.nextBoolean();
        for (Route candidate : routes) {
            Optional<Pick> pick = pick(candidate, day, people, random);
            if (pick.isPresent()) {
                route = candidate;
                kind = pick.get().kind();
                beforeNoon = pick.get().beforeNoon();
                break;
            }
        }
        String departure = route.departure();
        String arrival = route.arrival();
        // 떠나는 때는 "낮 12시 전" 아니면 "낮 12시 이후"다. 몇 시 몇 분 열차라고 정하지 않는다.
        Integer departBeforeHour = beforeNoon ? NOON_HOUR : null;
        Integer departFromHour = beforeNoon ? null : NOON_HOUR;
        String departTime = null;
        boolean fast = "fast".equals(kind);
        String kindLabel = kind == null ? null : (fast ? "빠른 열차" : "보통 열차");

        String when = dayOffset == 1 ? "내일" : "모레";
        String peopleLabel = peopleText(party);
        String hour = hourText(NOON_HOUR);
        // 예: "낮 12시 전", "낮 12시 이후"
        String leaves = hour + (beforeNoon ? " 전" : " 이후");
        // 마지막 결제 화면에서 무엇으로 낼지.
        MissionPay pay = MissionPay.pick(random);

        // 지시문과 한 줄 글. 정답에서 그대로 만든다.
        String goal = when + " " + departure + "에서 " + arrival + " 가는 " + leaves + "에 떠나는 "
                + (kindLabel == null ? "기차표를 " : kindLabel + " 표를 ")
                + peopleLabel + "으로 사세요. " + pay.sentence();

        List<String> texts = new ArrayList<>();
        texts.add(departure + "에서 " + arrival + " 가는 표");
        texts.add(when + " 출발");
        texts.add(peopleLabel);
        if (kindLabel != null) {
            texts.add(kindLabel);
        }
        texts.add(leaves + "에 출발");
        texts.add(pay.text());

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
        hints.add(beforeNoon
                ? "열차 목록에서 출발 시각을 보고 " + hour + " 전에 떠나는 열차를 고르세요. "
                        + hour + " 정각이나 그 뒤에 떠나는 열차는 안 돼요."
                : "열차 목록에서 출발 시각을 보고 " + hour + " 이후에 떠나는 열차를 고르세요. "
                        + hour + " 전에 떠나는 열차는 안 돼요. 안 보이면 \"다음 열차\"를 누르세요.");
        hints.add(pay.hint());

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
                        kind, departBeforeHour, departure, departTime, departFromHour, pay.code),
                rewarded));
        return new GeneratedMissionResponse(
                id, "train", null, null, title, situation, goal,
                level.code, level.timeLimitSec, hints, null, List.of(), written.isPresent(),
                rewarded ? creditService.dailyMissionCredit() : 0,
                new GeneratedMissionResponse.Train(
                        arrival, dayOffset, party.adults(), party.children(), party.seniors(),
                        kind, departBeforeHour, texts, departure, departTime, departFromHour, pay.code));
    }

    /** 빠른 열차(KTX 계열)인지. 앱이 열차 종류를 나누는 기준과 같다. */
    private static boolean isFast(TrainResponse train) {
        return train.type().startsWith("KTX");
    }

    /** 낮 12시 전에 떠나는 열차인지. 12시 정각은 "이후"다. */
    private static boolean leavesBeforeNoon(TrainResponse train) {
        return Integer.parseInt(train.departTime().substring(0, 2)) < NOON_HOUR;
    }

    /**
     * 그날 그 구간의 시간표를 보고 미션을 낮 12시 전으로 낼지 이후로 낼지, 열차 종류는 무엇으로 할지 고른다.
     * 자리가 사람 수만큼 남은 열차가 실제로 있는 것만 고른다(그래야 미션을 해낼 수 있다).
     * 전/이후를 먼저 반반으로 고르고(한쪽에만 열차가 있으면 그쪽), 그때 떠나는 열차 종류 중에서 반반으로 고른다.
     * 저장해 둔 시간표가 없거나 살 수 있는 열차가 한 편도 없으면 빈 값.
     */
    private Optional<Pick> pick(Route route, LocalDate date, int people, ThreadLocalRandom random) {
        Optional<TrainStation> from = trainStationRepository.findFirstByNameAndMajorTrue(route.departure());
        Optional<TrainStation> to = trainStationRepository.findFirstByNameAndMajorTrue(route.arrival());
        if (from.isEmpty() || to.isEmpty()) {
            return Optional.empty();
        }
        List<TrainResponse> trains = trainService.getSchedules(from.get().getId(), to.get().getId(), date)
                .stream()
                .filter(t -> t.seatsLeft() >= people)
                .toList();
        List<TrainResponse> morning = trains.stream().filter(TrainMissionGenerator::leavesBeforeNoon).toList();
        List<TrainResponse> afternoon = trains.stream().filter(t -> !leavesBeforeNoon(t)).toList();
        if (morning.isEmpty() && afternoon.isEmpty()) {
            return Optional.empty();
        }
        boolean beforeNoon = !morning.isEmpty() && (afternoon.isEmpty() || random.nextBoolean());
        List<TrainResponse> pool = beforeNoon ? morning : afternoon;
        boolean hasFast = pool.stream().anyMatch(TrainMissionGenerator::isFast);
        boolean hasNormal = pool.stream().anyMatch(t -> !isFast(t));
        boolean fast = hasFast && (!hasNormal || random.nextBoolean());
        return Optional.of(new Pick(fast ? "fast" : "normal", beforeNoon));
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

        return ollamaClient.chatJson(prompt)
                .flatMap(answer -> usableSituation(answer.path("situation").asString(""), alone));
    }

    /** AI가 쓴 상황 문장을 그대로 써도 되는지 본다. 써도 되면 다듬은 문장, 아니면 빈 값. */
    public static Optional<String> usableSituation(String written, boolean alone) {
        String situation = written == null ? "" : written.strip();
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
                || (alone && (BANNED_ALONE.stream().anyMatch(checked::contains)
                        || WITH_SOMEONE.matcher(checked).find()));
        return oneCleanSentence && !confusing ? Optional.of(checked) : Optional.empty();
    }
}