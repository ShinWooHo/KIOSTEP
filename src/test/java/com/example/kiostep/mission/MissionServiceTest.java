package com.example.kiostep.mission;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;
import com.example.kiostep.mission.domain.MissionStepLog;
import com.example.kiostep.mission.repository.MissionStepLogRepository;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import com.example.kiostep.cafe.dto.OrderRequest;
import com.example.kiostep.cafe.service.CafeService;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.service.MemberService;
import com.example.kiostep.mission.dto.MissionResultRequest;
import com.example.kiostep.mission.dto.MissionResultResponse;
import com.example.kiostep.mission.service.MissionService;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * 미션 서비스 테스트.
 * F-MS01 미션 결과 저장.
 */
@SpringBootTest
class MissionServiceTest {

    @Autowired
    MissionService missionService;

    @Autowired
    MemberService memberService;

    @Autowired
    CafeService cafeService;

    @Autowired
    MissionStepLogRepository stepLogRepository;

    @Test
    void F_MS01_도전_방식과_단계별_기록이_순서대로_저장된다() {
        Long memberId = memberService.signup(
                new SignupRequest("stepuser", "pw1234", "단계회원", 1950)).memberId();

        MissionResultResponse res = missionService.saveResult(new MissionResultRequest(
                memberId, "cafe1", "cafe", true, 30, null, null, "VOICE", List.of(
                new MissionResultRequest.Step("방법", 4000, 0, 1, 1, 1),
                new MissionResultRequest.Step("메뉴", 9000, 1, 3, 2, 1))));

        assertThat(res.inputMode()).isEqualTo("VOICE");
        List<MissionStepLog> logs = stepLogRepository.findByMissionResultMemberId(memberId);
        assertThat(logs)
                .extracting(MissionStepLog::getStepOrder, MissionStepLog::getStepName,
                        MissionStepLog::getMistakeCount)
                .containsExactlyInAnyOrder(tuple(1, "방법", 0), tuple(2, "메뉴", 1));
    }

    @Test
    void F_MS01_성공한_미션이_회원과_주문에_연결되어_저장된다() {
        Long memberId = memberService.signup(
                new SignupRequest("missionuser", "pw1234", "미션회원", 1955)).memberId();
        Long orderId = cafeService.createOrder(new OrderRequest("DINE_IN", List.of(
                new OrderRequest.Line("mega-americano", "hot", null, 1)
        ), memberId)).orderId();

        MissionResultResponse res = missionService.saveResult(new MissionResultRequest(
                memberId, "cafe1", "cafe", true, 42, "성공이면 지워져야 함", orderId));

        assertThat(res.resultId()).isNotNull();
        assertThat(res.memberId()).isEqualTo(memberId);
        assertThat(res.cafeOrderId()).isEqualTo(orderId);
        assertThat(res.success()).isTrue();
        assertThat(res.elapsedSec()).isEqualTo(42);
        assertThat(res.failReason()).isNull();
        // 정해 둔 미션(cafe1)은 크레딧이 걸린 오늘의 미션이 아니다.
        assertThat(res.credit()).isNull();
        assertThat(res.creditEarned()).isZero();
    }

    @Test
    void F_MS01_로그인_없이_실패한_미션도_이유와_함께_저장된다() {
        MissionResultResponse res = missionService.saveResult(new MissionResultRequest(
                null, "cafe2", "cafe", false, 200, "포장으로 골라야 해요.", null));

        assertThat(res.memberId()).isNull();
        assertThat(res.cafeOrderId()).isNull();
        assertThat(res.success()).isFalse();
        assertThat(res.failReason()).isEqualTo("포장으로 골라야 해요.");
    }

    @Test
    void F_MS02_내_기록만_최근_것부터_조회된다() {
        Long me = memberService.signup(
                new SignupRequest("historyme", "pw1234", "기록회원", null)).memberId();
        Long other = memberService.signup(
                new SignupRequest("historyother", "pw1234", "다른회원", null)).memberId();
        missionService.saveResult(new MissionResultRequest(
                me, "cafe1", "cafe", false, 50, "틀림", null));
        missionService.saveResult(new MissionResultRequest(
                me, "cafe2", "cafe", true, 60, null, null));
        missionService.saveResult(new MissionResultRequest(
                other, "cafe3", "cafe", true, 70, null, null));

        List<MissionResultResponse> mine = missionService.getResults(me);

        assertThat(mine).extracting(MissionResultResponse::missionId)
                .containsExactly("cafe2", "cafe1");
        assertThat(mine.get(0).createdAt()).isNotNull();
    }

    @Test
    void F_MS02_기록에_미션_내용과_가게와_단계별_기록이_함께_온다() {
        Long me = memberService.signup(
                new SignupRequest("detailme", "pw1234", "상세회원", null)).memberId();
        missionService.saveResult(new MissionResultRequest(
                me, "ai-fastfood-1", "fastfood", false, 80, "콜라를 골라야 해요.", null, "TOUCH",
                List.of(new MissionResultRequest.Step("메뉴", 5000, 0, 2, 0, 0),
                        new MissionResultRequest.Step("음료", 3000, 1, 1, 0, 0)),
                null, null, null, "불고기버거 세트", "불고기버거 세트를 콜라로 포장해 가세요.", "버거킹"));

        MissionResultResponse r = missionService.getResults(me).get(0);

        assertThat(r.businessType()).isEqualTo("fastfood");
        assertThat(r.missionTitle()).isEqualTo("불고기버거 세트");
        assertThat(r.missionGoal()).isEqualTo("불고기버거 세트를 콜라로 포장해 가세요.");
        assertThat(r.placeName()).isEqualTo("버거킹");
        assertThat(r.createdAt()).isNotNull();
        assertThat(r.steps()).extracting(MissionResultResponse.Step::order,
                        MissionResultResponse.Step::name, MissionResultResponse.Step::mistakeCount)
                .containsExactly(tuple(1, "메뉴", 0), tuple(2, "음료", 1));
    }

    @Test
    void F_MS01_없는_주문과는_연결할_수_없다() {
        assertThatThrownBy(() -> missionService.saveResult(new MissionResultRequest(
                null, "cafe1", "cafe", true, 10, null, 999_999L)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("주문");
    }
}