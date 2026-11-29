package com.example.kiostep.credit;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.example.kiostep.cafe.dto.OrderRequest;
import com.example.kiostep.cafe.service.CafeService;
import com.example.kiostep.credit.domain.CreditEntry;
import com.example.kiostep.credit.domain.CreditType;
import com.example.kiostep.credit.dto.CreditResponse;
import com.example.kiostep.credit.dto.ShopDtos;
import com.example.kiostep.credit.repository.CreditEntryRepository;
import com.example.kiostep.credit.service.CreditService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.member.service.MemberService;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import com.example.kiostep.mission.dto.MissionResultRequest;
import com.example.kiostep.mission.dto.MissionResultResponse;
import com.example.kiostep.mission.service.MissionGenerator;
import com.example.kiostep.mission.service.MissionService;
import java.time.LocalDateTime;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

/**
 * 크레딧 테스트.
 * F-CR01 내 크레딧 / F-CR02 오늘의 미션 크레딧 / F-CR03 크레딧샵 / F-A02 일주일마다 다시 확인.
 */
@SpringBootTest
class CreditServiceTest {

    @Autowired
    CreditService creditService;

    @Autowired
    CreditEntryRepository creditEntryRepository;

    @Autowired
    MemberService memberService;

    @Autowired
    MemberRepository memberRepository;

    @Autowired
    MissionGenerator missionGenerator;

    @Autowired
    MissionService missionService;

    @Autowired
    CafeService cafeService;

    /** 가입한 회원. verifiedDaysAgo가 null이면 나이 확인을 안 한 회원, 아니면 그만큼 전에 확인한 회원. */
    private Long member(String loginId, Integer verifiedDaysAgo) {
        Long id = memberService.signup(new SignupRequest(loginId, "pw1234", "크레딧회원", 1955)).memberId();
        if (verifiedDaysAgo != null) {
            Member m = memberRepository.findById(id).orElseThrow();
            m.confirmAge();
            ReflectionTestUtils.setField(
                    m, "ageVerifiedAt", LocalDateTime.now().minusDays(verifiedDaysAgo).plusMinutes(1));
            memberRepository.save(m);
        }
        return id;
    }

    /** 미션대로 주문하고 결과를 보낸다. */
    private MissionResultResponse solve(Long memberId, GeneratedMissionResponse mission) {
        Long orderId = cafeService.createOrder(new OrderRequest(
                mission.dining(),
                mission.lines().stream()
                        .map(l -> new OrderRequest.Line(l.menuItemId(), l.temperature(), null, l.quantity()))
                        .toList(),
                memberId)).orderId();
        return missionService.saveResult(new MissionResultRequest(
                memberId, mission.id(), "cafe", true, 30, null, orderId));
    }

    private int balance(Long memberId) {
        return creditService.getCredit(memberId).balance();
    }

    @Test
    void F_CR02_오늘의_미션을_해내면_100크레딧을_받고_하루에_한_번만_받는다() {
        Long id = member("credit01", 0);
        GeneratedMissionResponse mission = missionGenerator.generateCafe("mega", id, true);
        assertThat(mission.credit()).isEqualTo(100);

        MissionResultResponse first = solve(id, mission);

        assertThat(first.credit()).isEqualTo("EARNED");
        assertThat(first.creditEarned()).isEqualTo(100);
        assertThat(balance(id)).isEqualTo(100);
        assertThat(memberService.getMember(id).credit()).isEqualTo(100);

        // 같은 날 새 미션을 받아 또 해내도 더 받지 못한다.
        MissionResultResponse second = solve(id, missionGenerator.generateCafe("paik", id, true));

        assertThat(second.credit()).isEqualTo("ALREADY_TODAY");
        assertThat(second.creditEarned()).isZero();
        assertThat(balance(id)).isEqualTo(100);
    }

    @Test
    void F_CR02_나이_확인이_안_된_회원은_미션을_해내도_크레딧을_못_받는다() {
        Long id = member("credit02", null);

        MissionResultResponse res = solve(id, missionGenerator.generateCafe("mega", id, true));

        assertThat(res.success()).isTrue(); // 미션 기록은 그대로 남는다
        assertThat(res.credit()).isEqualTo("NOT_VERIFIED");
        assertThat(balance(id)).isZero();
    }

    @Test
    void F_A02_나이를_확인한_지_일주일이_지나면_다시_확인해야_크레딧을_받는다() {
        Long fresh = member("credit03a", 6);
        Long expired = member("credit03b", 8);

        assertThat(memberService.getMember(fresh).ageVerified()).isTrue();
        assertThat(memberService.getMember(fresh).ageVerifyExpired()).isFalse();
        assertThat(memberService.getMember(expired).ageVerified()).isFalse();
        assertThat(memberService.getMember(expired).ageVerifyExpired()).isTrue();

        assertThat(solve(fresh, missionGenerator.generateCafe("mega", fresh, true)).credit())
                .isEqualTo("EARNED");
        assertThat(solve(expired, missionGenerator.generateCafe("mega", expired, true)).credit())
                .isEqualTo("NOT_VERIFIED");
    }

    @Test
    void F_CR02_앱이_성공이라고_보내도_주문이_미션과_다르면_크레딧을_주지_않는다() {
        Long id = member("credit04", 0);
        GeneratedMissionResponse mission = missionGenerator.generateCafe("mega", id, true);
        // 미션과 상관없는 주문(같은 카페의 다른 메뉴를 3잔).
        String other = mission.lines().get(0).menuItemId().equals("mega-zero") ? "mega-megaade" : "mega-zero";
        Long orderId = cafeService.createOrder(new OrderRequest(mission.dining(), List.of(
                new OrderRequest.Line(other, null, null, 3)), id)).orderId();

        MissionResultResponse res = missionService.saveResult(new MissionResultRequest(
                id, mission.id(), "cafe", true, 30, null, orderId));

        assertThat(res.credit()).isNull();
        assertThat(balance(id)).isZero();
    }

    @Test
    void F_CR02_오늘의_미션이_아니거나_남의_미션이면_크레딧을_주지_않는다() {
        Long id = member("credit05", 0);
        Long other = member("credit05b", 0);

        // 미션 목록에서 새로 만든 미션(오늘의 미션 아님)
        assertThat(solve(id, missionGenerator.generateCafe("mega", id, false)).credit()).isNull();
        // 다른 회원이 받은 오늘의 미션
        assertThat(solve(id, missionGenerator.generateCafe("mega", other, true)).credit()).isNull();
        // 제한 시간을 넘긴 결과
        GeneratedMissionResponse timed;
        do {
            timed = missionGenerator.generateCafe("mega", id, true);
        } while (timed.timeLimitSec() == null);
        Long orderId = cafeService.createOrder(new OrderRequest(
                timed.dining(),
                timed.lines().stream()
                        .map(l -> new OrderRequest.Line(l.menuItemId(), l.temperature(), null, l.quantity()))
                        .toList(),
                id)).orderId();
        assertThat(missionService.saveResult(new MissionResultRequest(
                id, timed.id(), "cafe", true, timed.timeLimitSec() + 1, null, orderId)).credit()).isNull();

        assertThat(balance(id)).isZero();
    }

    @Test
    void F_CR03_크레딧을_교환권으로_바꾸면_그만큼_줄고_기록에_번호가_남는다() {
        Long id = member("credit06", 0);
        creditEntryRepository.save(new CreditEntry(
                memberRepository.findById(id).orElseThrow(), 1500, CreditType.MISSION, "오늘의 미션", null));

        ShopDtos.ExchangeResponse res = creditService.exchange(
                new ShopDtos.ExchangeRequest(id, "gs25-1000"));

        assertThat(res.productName()).isEqualTo("GS25 모바일 상품권 1,000원");
        assertThat(res.cost()).isEqualTo(1000);
        assertThat(res.voucherCode()).matches("KS-\\d{4}-\\d{4}-\\d{4}");
        assertThat(res.balance()).isEqualTo(500);

        CreditResponse credit = creditService.getCredit(id);
        assertThat(credit.balance()).isEqualTo(500);
        assertThat(credit.entries()).hasSize(2);
        CreditResponse.Entry latest = credit.entries().get(0); // 최근 것부터
        assertThat(latest.amount()).isEqualTo(-1000);
        assertThat(latest.type()).isEqualTo("EXCHANGE");
        assertThat(latest.voucherCode()).isEqualTo(res.voucherCode());

        // 남은 500으로는 1,000원권을 또 바꿀 수 없다.
        assertThatThrownBy(() -> creditService.exchange(new ShopDtos.ExchangeRequest(id, "naverpay-1000")))
                .isInstanceOfSatisfying(ResponseStatusException.class, e -> {
                    assertThat(e.getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
                    assertThat(e.getReason()).contains("500");
                });
        assertThat(balance(id)).isEqualTo(500);
    }

    @Test
    void F_CR03_나이_확인이_유효하지_않으면_바꿀_수_없다() {
        Long id = member("credit07", 8);
        creditEntryRepository.save(new CreditEntry(
                memberRepository.findById(id).orElseThrow(), 5000, CreditType.MISSION, "오늘의 미션", null));

        assertThatThrownBy(() -> creditService.exchange(new ShopDtos.ExchangeRequest(id, "gs25-1000")))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                        e -> assertThat(e.getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN));
        assertThat(balance(id)).isEqualTo(5000);
    }

    @Test
    void F_CR03_교환권은_네이버페이와_GS25가_있고_없는_교환권은_바꿀_수_없다() {
        assertThat(creditService.getProducts()).extracting(ShopDtos.Product::brand)
                .contains("네이버페이", "GS25");
        Long id = member("credit08", 0);

        assertThatThrownBy(() -> creditService.exchange(new ShopDtos.ExchangeRequest(id, "none")))
                .isInstanceOf(IllegalArgumentException.class);
    }
}
