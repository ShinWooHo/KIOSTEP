package com.example.kiostep.mission;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.member.service.MemberService;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import com.example.kiostep.mission.dto.MissionResultRequest;
import com.example.kiostep.mission.service.MissionService;
import com.example.kiostep.mission.service.TrainMissionGenerator;
import com.example.kiostep.train.domain.TrainSchedule;
import com.example.kiostep.train.domain.TrainStation;
import com.example.kiostep.train.repository.TrainScheduleRepository;
import com.example.kiostep.train.repository.TrainStationRepository;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.Set;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.transaction.annotation.Transactional;

/**
 * 기차 미션이 "낮 12시 전" 또는 "낮 12시 이후"에 떠나는 빠른/보통 열차로 나오고,
 * 전/이후와 열차 종류는 저장해 둔 시간표에 그때 떠나며 자리가 남은 열차가 있는 것으로만 정해지는지 (F-MS03).
 * 넣어 둔 역과 시간표는 테스트가 끝나면 되돌린다(다른 테스트는 시간표가 없는 길을 본다).
 */
@SpringBootTest
@Transactional
class TrainMissionTimetableTest {

    /** 낮 12시 전 보통 열차가 한 편도 없는 구간. 여기서 낮 12시 전 미션은 빠른 열차로만 나와야 한다. */
    private static final TrainMissionGenerator.Route FAST_ONLY_MORNING =
            new TrainMissionGenerator.Route("서울", "강릉");

    /** 낮 12시 이후 열차가 한 편도 없는 구간. 여기서는 낮 12시 전 미션만 나와야 한다. */
    private static final TrainMissionGenerator.Route MORNING_ONLY =
            new TrainMissionGenerator.Route("부산", "서울");

    @Autowired
    TrainMissionGenerator trainMissionGenerator;

    @Autowired
    MissionService missionService;

    @Autowired
    MemberService memberService;

    @Autowired
    MemberRepository memberRepository;

    @Autowired
    TrainStationRepository trainStationRepository;

    @Autowired
    TrainScheduleRepository trainScheduleRepository;

    /**
     * 구간마다
     * 낮 12시 전: 09:12 KTX(자리 넉넉), 08:30 무궁화호(자리 1개뿐), 10:00 KTX(매진)
     * 낮 12시 이후: 12:00 KTX(자리 넉넉, 정각은 "이후"다), 14:05 무궁화호(자리 넉넉)
     * [FAST_ONLY_MORNING] 구간에는 오전 무궁화호를, [MORNING_ONLY] 구간에는 낮 12시 이후 열차를 넣지 않는다.
     */
    @BeforeEach
    void timetable() {
        Set<String> names = new LinkedHashSet<>();
        for (TrainMissionGenerator.Route r : TrainMissionGenerator.ROUTES) {
            names.add(r.departure());
            names.add(r.arrival());
        }
        int order = 0;
        for (String name : names) {
            trainStationRepository.save(TrainStation.builder()
                    .id("ST-" + name).name(name).cityCode("11").major(true).sortOrder(order++).build());
        }
        // 그날 시간표가 없으면 가장 최근 날 것을 대신 쓰므로, 하루치만 넣어도 내일·모레 미션에 쓰인다.
        LocalDate day = LocalDate.now();
        for (TrainMissionGenerator.Route r : TrainMissionGenerator.ROUTES) {
            save(r, day, "101", "KTX", 9, 12, 10);
            if (!r.equals(FAST_ONLY_MORNING)) {
                save(r, day, "1205", "무궁화호", 8, 30, 1);
            }
            save(r, day, "103", "KTX", 10, 0, 0);
            if (!r.equals(MORNING_ONLY)) {
                save(r, day, "107", "KTX", 12, 0, 10);
                save(r, day, "1201", "무궁화호", 14, 5, 10);
            }
        }
    }

    private void save(TrainMissionGenerator.Route r, LocalDate day, String no, String grade,
                      int hour, int minute, int seatsLeft) {
        LocalDateTime departAt = day.atTime(hour, minute);
        trainScheduleRepository.save(TrainSchedule.builder()
                .runDate(day).trainNo(no).trainGrade(grade)
                .departStationId("ST-" + r.departure()).arriveStationId("ST-" + r.arrival())
                .departAt(departAt).arriveAt(departAt.plusHours(1))
                .adultPrice(20000).seatsLeft(seatsLeft).build());
    }

    private static boolean beforeNoon(GeneratedMissionResponse.Train t) {
        return t.departBeforeHour() != null;
    }

    @Test
    void F_MS03_시간표가_있으면_낮_12시_전이나_이후_미션이_나오고_살_수_있는_열차가_있는_것만_나온다() {
        Set<String> seen = new HashSet<>();
        Set<String> seenLevels = new HashSet<>();
        for (int i = 0; i < 200; i++) {
            GeneratedMissionResponse m = trainMissionGenerator.generateTrain();
            GeneratedMissionResponse.Train t = m.train();
            boolean before = beforeNoon(t);
            seen.add((before ? "before-" : "after-") + t.kind());
            seenLevels.add(m.level());

            // 몇 시 몇 분 열차라고 정하지 않고, 낮 12시 전이거나 이후다(둘 중 하나만).
            assertThat(t.departTime()).isNull();
            if (before) {
                assertThat(t.departBeforeHour()).isEqualTo(12);
                assertThat(t.departFromHour()).isNull();
            } else {
                assertThat(t.departFromHour()).isEqualTo(12);
            }
            assertThat(t.kind()).isIn("fast", "normal");

            TrainMissionGenerator.Route r = new TrainMissionGenerator.Route(t.departure(), t.arrival());
            int people = t.adults() + t.children() + t.seniors();
            if (before && "normal".equals(t.kind())) {
                // 오전 보통 열차는 자리가 1개뿐이라 혼자 가는 미션에만 나오고, 그 열차가 없는 구간에서는 안 나온다.
                assertThat(people).isEqualTo(1);
                assertThat(r).isNotEqualTo(FAST_ONLY_MORNING);
            }
            if (r.equals(MORNING_ONLY)) {
                // 낮 12시 이후 열차가 없는 구간에서는 "이후" 미션이 나오지 않는다.
                assertThat(before).isTrue();
            }

            String route = t.departure() + "에서 " + t.arrival();
            String leaves = before ? "낮 12시 전" : "낮 12시 이후";
            String kindLabel = "fast".equals(t.kind()) ? "빠른 열차" : "보통 열차";
            assertThat(m.goal())
                    .contains(route + " 가는 " + leaves + "에 떠나는 " + kindLabel + " 표를 ")
                    .contains("으로 사세요. 결제는 ")
                    .doesNotContain("분에 떠나는");
            assertThat(t.texts()).contains(kindLabel, leaves + "에 출발");
            assertThat(m.title()).endsWith(route + " 가는 " + kindLabel);
            assertThat(String.join(" ", m.hints()))
                    .contains(leaves + "에 떠나는 열차를 고르세요")
                    .doesNotContain("열차를 찾으세요");
        }
        // 전/이후와 빠른/보통이 모두 나오고, 쉬운 미션에도 종류와 시간 조건이 붙는다.
        assertThat(seen).containsExactlyInAnyOrder(
                "before-fast", "before-normal", "after-fast", "after-normal");
        assertThat(seenLevels).contains("easy", "normal", "hard");
    }

    @Test
    void F_CR02_낮_12시_전_미션은_11시_59분_열차까지_크레딧을_받는다() {
        Long id = member("timetable01");

        // 낮 12시 정각과 오후 열차는 "12시 전"이 아니다.
        GeneratedMissionResponse noon = mission(id, true);
        assertThat(buy(id, noon, ticket(noon.train(), "12:00")).credit()).isNull();
        GeneratedMissionResponse afternoon = mission(id, true);
        assertThat(buy(id, afternoon, ticket(afternoon.train(), "14:05")).credit()).isNull();

        // 미션이 정한 한 편이 아니라 12시 전이면 어느 열차든 된다.
        GeneratedMissionResponse mission = mission(id, true);
        assertThat(buy(id, mission, ticket(mission.train(), "11:59")).credit()).isEqualTo("EARNED");
    }

    @Test
    void F_CR02_낮_12시_이후_미션은_12시_정각_열차부터_크레딧을_받는다() {
        Long id = member("timetable03");

        // 11시 59분 열차는 "12시 이후"가 아니다.
        GeneratedMissionResponse morning = mission(id, false);
        assertThat(buy(id, morning, ticket(morning.train(), "11:59")).credit()).isNull();

        // 12시 정각 열차부터 된다.
        GeneratedMissionResponse mission = mission(id, false);
        assertThat(buy(id, mission, ticket(mission.train(), "12:00")).credit()).isEqualTo("EARNED");
    }

    @Test
    void F_CR02_낮_12시_이후_미션은_저녁_열차도_크레딧을_받는다() {
        Long id = member("timetable04");
        GeneratedMissionResponse mission = mission(id, false);
        assertThat(buy(id, mission, ticket(mission.train(), "19:30")).credit()).isEqualTo("EARNED");
    }

    @Test
    void 시각을_보내지_않는_예전_앱의_표는_떠나는_시만_본다() {
        Long id = member("timetable02");

        GeneratedMissionResponse mission = mission(id, true);
        GeneratedMissionResponse.Train t = mission.train();
        MissionResultRequest.TrainTicket oldAppTicket = new MissionResultRequest.TrainTicket(
                t.arrival(), LocalDate.now().plusDays(t.dayOffset()),
                t.adults(), t.children(), t.seniors(), t.kind(), 9, t.departure(), null);
        assertThat(buy(id, mission, oldAppTicket).credit()).isEqualTo("EARNED");
    }

    /** 크레딧을 받을 수 있는(나이를 확인한) 회원. */
    private Long member(String loginId) {
        Long id = memberService.signup(new SignupRequest(loginId, "pw1234", "시간표회원", 1955)).memberId();
        Member member = memberRepository.findById(id).orElseThrow();
        member.confirmAge();
        memberRepository.save(member);
        return id;
    }

    /** 낮 12시 전([before]) 또는 이후 미션이 나올 때까지 오늘의 미션을 다시 받는다. */
    private GeneratedMissionResponse mission(Long memberId, boolean before) {
        GeneratedMissionResponse m;
        do {
            m = trainMissionGenerator.generateTrain(memberId, true);
        } while (beforeNoon(m.train()) != before);
        return m;
    }

    /** 미션대로 산 표인데 떠나는 시각만 [departTime]("09:12")인 표. */
    private static MissionResultRequest.TrainTicket ticket(GeneratedMissionResponse.Train t, String departTime) {
        return new MissionResultRequest.TrainTicket(
                t.arrival(), LocalDate.now().plusDays(t.dayOffset()),
                t.adults(), t.children(), t.seniors(), t.kind(),
                Integer.parseInt(departTime.substring(0, 2)), t.departure(), departTime);
    }

    private com.example.kiostep.mission.dto.MissionResultResponse buy(
            Long memberId, GeneratedMissionResponse mission, MissionResultRequest.TrainTicket ticket) {
        return missionService.saveResult(new MissionResultRequest(
                memberId, mission.id(), "train", true, 30, null, null, "TOUCH", null, ticket));
    }
}
