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
 * 기차 미션이 "낮 12시 전에 떠나는 빠른/보통 열차"로 나오고, 열차 종류는 저장해 둔 시간표에서
 * 낮 12시 전에 떠나며 자리가 남은 열차가 있는 종류로만 정해지는지 (F-MS03).
 * 넣어 둔 역과 시간표는 테스트가 끝나면 되돌린다(다른 테스트는 시간표가 없는 길을 본다).
 */
@SpringBootTest
@Transactional
class TrainMissionTimetableTest {

    /** 낮 12시 전 보통 열차가 한 편도 없는 구간. 여기서는 빠른 열차 미션만 나와야 한다. */
    private static final TrainMissionGenerator.Route FAST_ONLY =
            new TrainMissionGenerator.Route("서울", "강릉");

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
     * 구간마다: 09:12 KTX(자리 넉넉), 08:30 무궁화호(자리 1개뿐), 14:05 무궁화호(자리 넉넉, 오후),
     * 10:00 KTX(매진), 12:00 KTX(낮 12시 정각은 "12시 전"이 아니다).
     * [FAST_ONLY] 구간에는 오전 무궁화호를 넣지 않는다.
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
            if (!r.equals(FAST_ONLY)) {
                save(r, day, "1205", "무궁화호", 8, 30, 1);
            }
            save(r, day, "1201", "무궁화호", 14, 5, 10);
            save(r, day, "103", "KTX", 10, 0, 0);
            save(r, day, "107", "KTX", 12, 0, 10);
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

    @Test
    void F_MS03_시간표가_있으면_모든_미션이_낮_12시_전에_떠나는_열차이고_종류는_그런_열차가_있는_것만_나온다() {
        Set<String> seenKinds = new HashSet<>();
        Set<String> seenLevels = new HashSet<>();
        for (int i = 0; i < 120; i++) {
            GeneratedMissionResponse m = trainMissionGenerator.generateTrain();
            GeneratedMissionResponse.Train t = m.train();
            seenKinds.add(t.kind());
            seenLevels.add(m.level());

            // 몇 시 몇 분 열차라고 정하지 않고, 늘 낮 12시 전이다.
            assertThat(t.departBeforeHour()).isEqualTo(12);
            assertThat(t.departTime()).isNull();

            String route = t.departure() + "에서 " + t.arrival();
            int people = t.adults() + t.children() + t.seniors();
            if ("fast".equals(t.kind())) {
                assertThat(m.goal()).contains(route + " 가는 낮 12시 전에 떠나는 빠른 열차 표를 ");
                assertThat(t.texts()).contains("빠른 열차", "낮 12시 전에 출발");
                assertThat(m.title()).endsWith(route + " 가는 빠른 열차");
            } else {
                assertThat(t.kind()).isEqualTo("normal");
                // 오전 보통 열차는 자리가 1개뿐이라 혼자 가는 미션에만 나온다.
                assertThat(people).isEqualTo(1);
                // 오전 보통 열차가 없는 구간에서는 보통 열차 미션이 나오지 않는다.
                assertThat(new TrainMissionGenerator.Route(t.departure(), t.arrival())).isNotEqualTo(FAST_ONLY);
                assertThat(m.goal()).contains(route + " 가는 낮 12시 전에 떠나는 보통 열차 표를 ");
                assertThat(t.texts()).contains("보통 열차", "낮 12시 전에 출발");
                assertThat(m.title()).endsWith(route + " 가는 보통 열차");
            }
            assertThat(m.goal()).endsWith("으로 사세요.").doesNotContain("분에 떠나는");
            assertThat(String.join(" ", m.hints()))
                    .contains("낮 12시 전에 떠나는 열차를 고르세요")
                    .doesNotContain("열차를 찾으세요");
        }
        // 빠른 열차와 보통 열차가 모두 나오고, 쉬운 미션에도 종류와 "12시 전"이 붙는다.
        assertThat(seenKinds).containsExactlyInAnyOrder("fast", "normal");
        assertThat(seenLevels).contains("easy", "normal", "hard");
    }

    @Test
    void F_CR02_낮_12시_전에_떠나는_열차면_어느_열차든_크레딧을_받고_12시부터는_못_받는다() {
        Long id = memberService.signup(new SignupRequest("timetable01", "pw1234", "시간표회원", 1955)).memberId();
        Member member = memberRepository.findById(id).orElseThrow();
        member.confirmAge();
        memberRepository.save(member);

        // 낮 12시 정각에 떠나는 열차는 "12시 전"이 아니다.
        GeneratedMissionResponse noon = trainMissionGenerator.generateTrain(id, true);
        assertThat(buy(id, noon, ticket(noon.train(), "12:00")).credit()).isNull();

        // 오후 열차도 안 된다.
        GeneratedMissionResponse afternoon = trainMissionGenerator.generateTrain(id, true);
        assertThat(buy(id, afternoon, ticket(afternoon.train(), "14:05")).credit()).isNull();

        // 11시 59분 열차는 된다. 미션이 정한 한 편이 아니라 12시 전이면 어느 열차든 된다.
        GeneratedMissionResponse mission = trainMissionGenerator.generateTrain(id, true);
        assertThat(buy(id, mission, ticket(mission.train(), "11:59")).credit()).isEqualTo("EARNED");
    }

    @Test
    void 시각을_보내지_않는_예전_앱의_표는_떠나는_시만_본다() {
        Long id = memberService.signup(new SignupRequest("timetable02", "pw1234", "시간표회원", 1955)).memberId();
        Member member = memberRepository.findById(id).orElseThrow();
        member.confirmAge();
        memberRepository.save(member);

        GeneratedMissionResponse mission = trainMissionGenerator.generateTrain(id, true);
        GeneratedMissionResponse.Train t = mission.train();
        MissionResultRequest.TrainTicket oldAppTicket = new MissionResultRequest.TrainTicket(
                t.arrival(), LocalDate.now().plusDays(t.dayOffset()),
                t.adults(), t.children(), t.seniors(), t.kind(), 9, t.departure(), null);
        assertThat(buy(id, mission, oldAppTicket).credit()).isEqualTo("EARNED");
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
