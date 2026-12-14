package com.example.kiostep.mission;

import static org.assertj.core.api.Assertions.assertThat;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.service.MemberService;
import com.example.kiostep.mission.dto.MissionResultRequest;
import com.example.kiostep.mission.dto.MissionStatsResponse;
import com.example.kiostep.mission.dto.MissionStatsResponse.Attempt;
import com.example.kiostep.mission.dto.MissionStatsResponse.InputStat;
import com.example.kiostep.mission.dto.MissionStatsResponse.ReasonCount;
import com.example.kiostep.mission.dto.MissionStatsResponse.StepStat;
import com.example.kiostep.mission.dto.MissionStatsResponse.Summary;
import com.example.kiostep.mission.service.MissionService;
import com.example.kiostep.mission.service.MissionStatsService;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * 미션 통계 테스트.
 * F-MS04 요약 / 단계별 / 실패 이유 / 말 vs 버튼.
 */
@SpringBootTest
class MissionStatsServiceTest {

    @Autowired
    MissionService missionService;

    @Autowired
    MissionStatsService statsService;

    @Autowired
    MemberService memberService;

    @Test
    void F_MS04_카페_기록으로_요약_단계별_말과_버튼_통계를_낸다() {
        Long me = memberService.signup(
                new SignupRequest("statsuser", "pw1234", "통계회원", 1950)).memberId();
        missionService.saveResult(new MissionResultRequest(
                me, "cafe1", "cafe", false, 120, "포장으로 골라야 해요.", null, "TOUCH",
                List.of(step("방법", 10000, 1, 0, 0), step("메뉴", 60000, 2, 0, 0))));
        missionService.saveResult(new MissionResultRequest(
                me, "cafe2", "cafe", true, 80, null, null, "VOICE",
                List.of(step("방법", 8000, 0, 2, 1), step("메뉴", 40000, 1, 3, 2))));
        missionService.saveResult(new MissionResultRequest(
                me, "cafe3", "cafe", true, 60, null, null, "VOICE",
                List.of(step("방법", 6000, 0, 1, 1), step("메뉴", 30000, 0, 2, 2))));
        // 기차 기록은 카페 통계에서 빠진다.
        missionService.saveResult(new MissionResultRequest(
                me, "train1", "train", true, 90, null, null, "TOUCH", null));

        MissionStatsResponse stats = statsService.getStats(me, "cafe");

        assertThat(stats.summary()).isEqualTo(new Summary(3, 2, 87));
        assertThat(stats.recent()).extracting(Attempt::elapsedSec).containsExactly(120, 80, 60);
        assertThat(stats.recent()).extracting(Attempt::businessType).containsOnly("cafe");
        assertThat(stats.weekly()).hasSize(1);
        assertThat(stats.steps()).containsExactly(
                new StepStat("방법", 3, 8.0, 1), new StepStat("메뉴", 3, 43.3, 3));
        assertThat(stats.failReasons()).containsExactly(new ReasonCount("포장으로 골라야 해요.", 1));

        InputStat voice = stats.byInput().get(0);
        InputStat touch = stats.byInput().get(1);
        assertThat(voice.mode()).isEqualTo("VOICE");
        assertThat(voice.total()).isEqualTo(2);
        assertThat(voice.voiceRetry()).isEqualTo(2);
        assertThat(touch.mode()).isEqualTo("TOUCH");
        assertThat(touch.total()).isEqualTo(1);
        assertThat(touch.mistakes()).isEqualTo(3);

        // 업종을 안 주면 모두 합친다.
        MissionStatsResponse all = statsService.getStats(me, null);
        assertThat(all.summary().total()).isEqualTo(4);
        // 최근 기록마다 업종이 붙어 있어 앱이 같은 업종끼리만 견줄 수 있다.
        assertThat(all.recent()).extracting(Attempt::businessType)
                .containsExactly("cafe", "cafe", "cafe", "train");
    }

    private static MissionResultRequest.Step step(String name, int ms, int mistakes,
                                                  int voiceTry, int voiceOk) {
        return new MissionResultRequest.Step(name, ms, mistakes, 0, voiceTry, voiceOk);
    }
}