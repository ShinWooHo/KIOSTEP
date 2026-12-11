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
 * 기차 미션이 저장해 둔 시간표에서 실제 열차를 골라 "몇 시 몇 분에 떠나는 빠른/보통 열차"로 나오는지 (F-MS03).
 * 넣어 둔 역과 시간표는 테스트가 끝나면 되돌린다(다른 테스트는 시간표가 없는 길을 본다).
 */
@SpringBootTest
@Transactional
class TrainMissionTimetableTest {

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

    /** 구간마다: 09:12 KTX, 14:05 무궁화호, 그리고 미션에 나오면 안 되는 열차 셋(매진, 너무 이른 시각, 너무 늦은 시각). */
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
            save(r, day, "1201", "무궁화호", 14, 5, 10);
            save(r, day, "103", "KTX", 10, 0, 0);
            save(r, day, "105", "KTX", 5, 10, 10);
            save(r, day, "1203", "무궁화호", 22, 30, 10);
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
    void F_MS03_시간표가_있으면_모든_미션이_실제_열차의_종류와_떠나는_시각을_정한다() {
        Set<String> seenKinds = new HashSet<>();
        Set<String> seenLevels = new HashSet<>();
        for (int i = 0; i < 80; i++) {
            GeneratedMissionResponse m = trainMissionGenerator.generateTrain();
            GeneratedMissionResponse.Train t = m.train();
            seenKinds.add(t.kind());
            seenLevels.add(m.level());

            // 자리가 있고 낮에 떠나는 두 열차 중 하나만 나온다.
            assertThat(t.departBeforeHour()).isNull();
            String route = t.departure() + "에서 " + t.arrival();
            if ("fast".equals(t.kind())) {
                assertThat(t.departTime()).isEqualTo("09:12");
                assertThat(m.goal()).contains(route + " 가는 오전 9시 12분에 떠나는 빠른 열차 표를 ");
                assertThat(t.texts()).contains("빠른 열차", "오전 9시 12분 출발");
                assertThat(m.title()).endsWith(route + " 가는 빠른 열차");
            } else {
                assertThat(t.kind()).isEqualTo("normal");
                assertThat(t.departTime()).isEqualTo("14:05");
                assertThat(m.goal()).contains(route + " 가는 오후 2시 5분에 떠나는 보통 열차 표를 ");
                assertThat(t.texts()).contains("보통 열차", "오후 2시 5분 출발");
                assertThat(m.title()).endsWith(route + " 가는 보통 열차");
            }
            assertThat(m.goal()).endsWith("으로 사세요.");
            assertThat(String.join(" ", m.hints())).contains("에 떠나는 열차를 찾으세요");
        }
        // 빠른 열차와 보통 열차가 모두 나오고, 쉬운 미션에도 종류와 시각이 붙는다.
        assertThat(seenKinds).containsExactlyInAnyOrder("fast", "normal");
        assertThat(seenLevels).contains("easy", "normal", "hard");
    }

    @Test
    void F_CR02_미션이_정한_시각의_열차를_사야_크레딧을_받는다() {
        Long id = memberService.signup(new SignupRequest("timetable01", "pw1234", "시간표회원", 1955)).memberId();
        Member member = memberRepository.findById(id).orElseThrow();
        member.confirmAge();
        memberRepository.save(member);

        GeneratedMissionResponse wrongTimeMission = trainMissionGenerator.generateTrain(id, true);
        GeneratedMissionResponse.Train w = wrongTimeMission.train();
        // 같은 시(時)의 다른 열차(예: 09:40)를 사면 안 된다.
        String otherTime = w.departTime().substring(0, 3) + "40";
        assertThat(buy(id, wrongTimeMission, ticket(w, otherTime)).credit()).isNull();

        GeneratedMissionResponse mission = trainMissionGenerator.generateTrain(id, true);
        GeneratedMissionResponse.Train t = mission.train();
        assertThat(buy(id, mission, ticket(t, t.departTime())).credit()).isEqualTo("EARNED");
    }

    @Test
    void 시각을_보내지_않는_예전_앱의_표는_떠나는_시만_본다() {
        Long id = memberService.signup(new SignupRequest("timetable02", "pw1234", "시간표회원", 1955)).memberId();
        Member member = memberRepository.findById(id).orElseThrow();
        member.confirmAge();
        memberRepository.save(member);

        GeneratedMissionResponse mission = trainMissionGenerator.generateTrain(id, true);
        assertThat(buy(id, mission, ticket(mission.train(), null)).credit()).isEqualTo("EARNED");
    }

    private static MissionResultRequest.TrainTicket ticket(GeneratedMissionResponse.Train t, String departTime) {
        return new MissionResultRequest.TrainTicket(
                t.arrival(), LocalDate.now().plusDays(t.dayOffset()),
                t.adults(), t.children(), t.seniors(), t.kind(),
                Integer.parseInt(t.departTime().substring(0, 2)), t.departure(), departTime);
    }

    private com.example.kiostep.mission.dto.MissionResultResponse buy(
            Long memberId, GeneratedMissionResponse mission, MissionResultRequest.TrainTicket ticket) {
        return missionService.saveResult(new MissionResultRequest(
                memberId, mission.id(), "train", true, 30, null, null, "TOUCH", null, ticket));
    }
}
