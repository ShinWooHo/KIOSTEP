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
import com.example.kiostep.mission.service.ExtraMissionGenerator;
import com.example.kiostep.mission.service.HospitalMissionGenerator;
import com.example.kiostep.mission.service.MissionGenerator;
import com.example.kiostep.mission.service.MissionService;
import com.example.kiostep.mission.service.TrainMissionGenerator;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.jdbc.Sql;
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

    @Autowired
    TrainMissionGenerator trainMissionGenerator;

    @Autowired
    HospitalMissionGenerator hospitalMissionGenerator;

    @Autowired
    ExtraMissionGenerator extraMissionGenerator;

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

    /** 미션대로 주문하고, [pay]로 결제했다고 결과를 보낸다(결제 수단을 보내는 지금 앱). */
    private MissionResultResponse solvePaying(Long memberId, GeneratedMissionResponse mission, String pay) {
        Long orderId = cafeService.createOrder(new OrderRequest(
                mission.dining(),
                mission.lines().stream()
                        .map(l -> new OrderRequest.Line(l.menuItemId(), l.temperature(), null, l.quantity()))
                        .toList(),
                memberId)).orderId();
        return missionService.saveResult(new MissionResultRequest(
                memberId, mission.id(), "cafe", true, 30, null, orderId, "TOUCH", null, null, null,
                null, null, null, null, pay));
    }

    @Test
    void F_CR02_카페_미션은_주문이_맞아도_미션과_다른_결제_수단으로_내면_크레딧을_주지_않는다() {
        Long id = member("credit31", 0);
        GeneratedMissionResponse mission = missionGenerator.generateCafe("mega", id, true);
        assertThat(mission.pay()).isIn("card", "phone", "coupon");
        String otherPay = "card".equals(mission.pay()) ? "coupon" : "card";

        assertThat(solvePaying(id, mission, otherPay).credit()).isNull();
        assertThat(balance(id)).isZero();
        // 미션이 정한 결제 수단으로 내면 받는다.
        assertThat(solvePaying(id, mission, mission.pay()).credit()).isEqualTo("EARNED");
        assertThat(balance(id)).isEqualTo(100);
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
    void F_CR02_실제_나이가_50세_아래면_나이_확인이_돼_있어도_크레딧을_못_받는다() {
        // 예전 기준으로 나이 확인을 받아 둔 40대 회원.
        int birthYear = java.time.Year.now().getValue() - 45;
        Long id = memberService.signup(new SignupRequest("credit-young45", "pw1234", "사십대", birthYear)).memberId();
        Member m = memberRepository.findById(id).orElseThrow();
        m.confirmAge();
        memberRepository.save(m);

        MissionResultResponse res = solve(id, missionGenerator.generateCafe("mega", id, true));

        assertThat(res.success()).isTrue();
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
        String other = mission.lines().get(0).menuItemId().equals("mega-lemonade") ? "mega-megaade" : "mega-lemonade";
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

    /** 기차 미션의 정답대로 산 표. 출발 시각은 미션이 정한 시각보다 한 시간 이르게 잡는다. */
    private MissionResultRequest.TrainTicket rightTicket(GeneratedMissionResponse mission) {
        GeneratedMissionResponse.Train t = mission.train();
        return new MissionResultRequest.TrainTicket(
                t.arrival(), LocalDate.now().plusDays(t.dayOffset()),
                t.adults(), t.children(), t.seniors(),
                t.kind() == null ? "normal" : t.kind(),
                t.departBeforeHour() == null ? 14 : t.departBeforeHour() - 1,
                t.departure(), t.departTime(), t.pay());
    }

    /** [ticket]과 같은 표인데 결제 수단만 [pay]인 표. */
    private static MissionResultRequest.TrainTicket paidWith(
            MissionResultRequest.TrainTicket ticket, String pay) {
        return new MissionResultRequest.TrainTicket(
                ticket.arrival(), ticket.date(), ticket.adults(), ticket.children(),
                ticket.seniors(), ticket.kind(), ticket.departHour(), ticket.departure(),
                ticket.departTime(), pay);
    }

    private MissionResultResponse buy(Long memberId, GeneratedMissionResponse mission,
                                      MissionResultRequest.TrainTicket ticket) {
        return missionService.saveResult(new MissionResultRequest(
                memberId, mission.id(), "train", true, 30, null, null, "TOUCH", null, ticket));
    }

    @Test
    void F_CR02_기차_오늘의_미션도_미션대로_표를_사면_크레딧을_받는다() {
        Long id = member("credit10", 0);
        GeneratedMissionResponse mission = trainMissionGenerator.generateTrain(id, true);
        assertThat(mission.credit()).isEqualTo(100);

        MissionResultResponse res = buy(id, mission, rightTicket(mission));

        assertThat(res.credit()).isEqualTo("EARNED");
        assertThat(balance(id)).isEqualTo(100);

        // 카페와 기차를 합쳐 하루에 한 번이다.
        assertThat(solve(id, missionGenerator.generateCafe("mega", id, true)).credit())
                .isEqualTo("ALREADY_TODAY");
        assertThat(balance(id)).isEqualTo(100);
    }

    @Test
    void F_CR02_기차_미션과_다른_표를_샀거나_표를_안_보내면_크레딧을_주지_않는다() {
        Long id = member("credit11", 0);
        GeneratedMissionResponse mission = trainMissionGenerator.generateTrain(id, true);
        MissionResultRequest.TrainTicket right = rightTicket(mission);

        // 날짜가 하루 다른 표
        assertThat(buy(id, mission, new MissionResultRequest.TrainTicket(
                right.arrival(), right.date().plusDays(1), right.adults(), right.children(),
                right.seniors(), right.kind(), right.departHour(), right.departure(),
                right.departTime())).credit()).isNull();
        // 사람 수가 다른 표
        assertThat(buy(id, mission, new MissionResultRequest.TrainTicket(
                right.arrival(), right.date(), right.adults() + 1, right.children(),
                right.seniors(), right.kind(), right.departHour(), right.departure(),
                right.departTime())).credit()).isNull();
        // 출발역이 다른 표
        String otherDeparture = "서울".equals(right.departure()) ? "부산" : "서울";
        assertThat(buy(id, mission, new MissionResultRequest.TrainTicket(
                right.arrival(), right.date(), right.adults(), right.children(),
                right.seniors(), right.kind(), right.departHour(), otherDeparture,
                right.departTime())).credit()).isNull();
        // 표는 맞는데 미션과 다른 결제 수단으로 낸 표
        assertThat(right.pay()).isIn("card", "phone", "coupon");
        String otherPay = "card".equals(right.pay()) ? "phone" : "card";
        assertThat(buy(id, mission, paidWith(right, otherPay)).credit()).isNull();
        // 산 표를 보내지 않은 결과(예전 앱)
        assertThat(buy(id, mission, null).credit()).isNull();
        // 오늘의 미션이 아닌 기차 미션
        GeneratedMissionResponse practice = trainMissionGenerator.generateTrain(id, false);
        assertThat(practice.credit()).isZero();
        assertThat(buy(id, practice, rightTicket(practice)).credit()).isNull();

        assertThat(balance(id)).isZero();
    }

    /** 병원 미션의 정답대로 한 방문. 회원은 1955년생으로 가입했다. */
    private MissionResultRequest.HospitalVisit rightVisit(GeneratedMissionResponse mission, int birthYy) {
        GeneratedMissionResponse.Hospital h = mission.hospital();
        return new MissionResultRequest.HospitalVisit(
                h.service(), h.reserved(), h.departmentId(), birthYy);
    }

    private MissionResultResponse visit(Long memberId, GeneratedMissionResponse mission,
                                        MissionResultRequest.HospitalVisit visit) {
        return missionService.saveResult(new MissionResultRequest(
                memberId, mission.id(), "hospital", true, 30, null, null, "TOUCH", null, null, visit));
    }

    @Test
    void F_CR02_병원_오늘의_미션도_업무와_출생연도가_맞으면_크레딧을_받고_하루_한_번이다() {
        Long id = member("credit12", 0);
        GeneratedMissionResponse mission = hospitalMissionGenerator.generateHospital(id, true);
        assertThat(mission.businessType()).isEqualTo("hospital");
        assertThat(mission.credit()).isEqualTo(100);

        MissionResultResponse res = visit(id, mission, rightVisit(mission, 55));

        assertThat(res.credit()).isEqualTo("EARNED");
        assertThat(balance(id)).isEqualTo(100);

        // 카페·기차·병원을 합쳐 하루에 한 번이다.
        GeneratedMissionResponse train = trainMissionGenerator.generateTrain(id, true);
        assertThat(buy(id, train, rightTicket(train)).credit()).isEqualTo("ALREADY_TODAY");
        GeneratedMissionResponse again = hospitalMissionGenerator.generateHospital(id, true);
        assertThat(visit(id, again, rightVisit(again, 55)).credit()).isEqualTo("ALREADY_TODAY");
        assertThat(balance(id)).isEqualTo(100);
    }

    @Test
    void F_CR02_병원_미션은_본인_확인의_출생연도가_다르거나_다른_업무를_하면_크레딧을_주지_않는다() {
        Long id = member("credit13", 0);
        GeneratedMissionResponse mission = hospitalMissionGenerator.generateHospital(id, true);
        GeneratedMissionResponse.Hospital h = mission.hospital();

        // 가입할 때 적은 출생연도(1955)와 다른 생년월일을 눌렀다.
        assertThat(visit(id, mission, rightVisit(mission, 60)).credit()).isNull();
        // 다른 업무를 했다.
        String other = h.service().equals("payment") ? "certificate" : "payment";
        assertThat(visit(id, mission, new MissionResultRequest.HospitalVisit(
                other, false, null, 55)).credit()).isNull();
        // 한 일을 보내지 않은 결과(예전 앱)
        assertThat(visit(id, mission, null).credit()).isNull();
        // 오늘의 미션이 아닌 병원 미션
        GeneratedMissionResponse practice = hospitalMissionGenerator.generateHospital(id, false);
        assertThat(practice.credit()).isZero();
        assertThat(visit(id, practice, rightVisit(practice, 55)).credit()).isNull();

        assertThat(balance(id)).isZero();
    }

    /** 패스트푸드·영화관·공항 미션의 정답 값을 "값|값|값"으로 잇는다(앱이 보내는 글과 같은 모양). */
    private String answerOf(GeneratedMissionResponse m) {
        Map<String, Object> s = m.extra().spec();
        return switch (m.businessType()) {
            case "fastfood" -> String.join("|", (String) s.get("brand"), (String) s.get("dining"),
                    (String) s.get("burger"), Boolean.TRUE.equals(s.get("set")) ? "1" : "0",
                    s.get("side") == null ? "-" : (String) s.get("side"),
                    s.get("drink") == null ? "-" : (String) s.get("drink"),
                    (String) s.get("pay"));
            case "cinema" -> String.join("|", (String) s.get("movie"), (String) s.get("time"),
                    String.valueOf(s.get("adults")), String.valueOf(s.get("teens")),
                    String.valueOf(s.get("seniors")), (String) s.get("pay"));
            default -> String.join("|", (String) s.get("flightId"),
                    s.get("seat") == null ? "-" : (String) s.get("seat"), String.valueOf(s.get("bags")),
                    (String) s.get("idMethod"));
        };
    }

    private MissionResultResponse finish(Long memberId, GeneratedMissionResponse m, String answer) {
        return missionService.saveResult(new MissionResultRequest(
                memberId, m.id(), m.businessType(), true, 30, null, null, "TOUCH", null, null, null,
                answer));
    }

    @Test
    @Sql(statements = """
            insert into cinema_movie (snapshot_date, rank_no, title, open_date, audience, poster_url)
            values ('2026-11-10', 1, '미션 검증 영화', '2026-11-01', 300, 'https://image.tmdb.org/t/p/w500/test.jpg');
            """)
    void F_CR02_패스트푸드_영화관_공항_오늘의_미션도_정답대로_하면_크레딧을_받는다() {
        Long fast = member("credit20", 0);
        Long cinema = member("credit21", 0);
        Long airport = member("credit22", 0);

        GeneratedMissionResponse f = extraMissionGenerator.generateFastfood(fast, true);
        GeneratedMissionResponse c = extraMissionGenerator.generateCinema(cinema, true);
        GeneratedMissionResponse a = extraMissionGenerator.generateAirport(airport, true);
        assertThat(List.of(f.credit(), c.credit(), a.credit())).containsOnly(100);
        // 영화 미션은 외부 API 없이 테스트 DB의 작품으로 만든다.
        assertThat(c.extra().texts()).isNotEmpty();
        assertThat(a.goal()).contains("체크인");

        assertThat(finish(fast, f, answerOf(f)).credit()).isEqualTo("EARNED");
        assertThat(finish(cinema, c, answerOf(c)).credit()).isEqualTo("EARNED");
        assertThat(finish(airport, a, answerOf(a)).credit()).isEqualTo("EARNED");

        // 하루 한 번은 새 업종에도 똑같이 적용된다.
        GeneratedMissionResponse again = extraMissionGenerator.generateCinema(fast, true);
        assertThat(finish(fast, again, answerOf(again)).credit()).isEqualTo("ALREADY_TODAY");
    }

    @Test
    @Sql(statements = """
            insert into cinema_movie (snapshot_date, rank_no, title, open_date, audience, poster_url)
            values ('2026-11-10', 2, '결제 검증 영화', '2026-11-01', 300, 'https://image.tmdb.org/t/p/w500/test.jpg');
            """)
    void F_CR02_패스트푸드_영화관_공항_미션은_한_일이_정답과_다르면_크레딧을_주지_않는다() {
        Long id = member("credit23", 0);
        GeneratedMissionResponse f = extraMissionGenerator.generateFastfood(id, true);

        assertThat(finish(id, f, answerOf(f) + "x").credit()).isNull();
        assertThat(finish(id, f, null).credit()).isNull();
        // 패스트푸드는 주문이 맞아도 미션과 다른 결제 수단으로 내면 안 된다.
        String rightFood = answerOf(f);
        String paid = (String) f.extra().spec().get("pay");
        assertThat(paid).isIn("card", "phone", "coupon");
        assertThat(rightFood).endsWith("|" + paid);
        String otherPay = "card".equals(paid) ? "coupon" : "card";
        assertThat(finish(id, f, rightFood.substring(0, rightFood.lastIndexOf('|') + 1) + otherPay)
                .credit()).isNull();
        // 지시문 끝과 한 줄 글 끝에 무엇으로 결제할지 적혀 있다.
        assertThat(f.goal()).contains(" 결제는 ").endsWith("로 하세요.");
        assertThat(f.extra().texts()).last().asString().endsWith("로 결제하기");
        // 영화관도 예매가 맞아도 미션과 다른 결제 수단으로 내면 안 된다.
        GeneratedMissionResponse c = extraMissionGenerator.generateCinema(id, true);
        String rightMovie = answerOf(c);
        String moviePay = (String) c.extra().spec().get("pay");
        // 영화관 결제 화면에는 쿠폰 단추가 없어, 미션은 카드나 휴대폰 중 하나를 정한다.
        assertThat(moviePay).isIn("card", "phone");
        String otherMoviePay = "card".equals(moviePay) ? "phone" : "card";
        assertThat(finish(id, c, rightMovie.substring(0, rightMovie.lastIndexOf('|') + 1) + otherMoviePay)
                .credit()).isNull();
        assertThat(c.goal()).contains("예매하세요. 결제는 ").endsWith("로 하세요.");
        assertThat(c.extra().texts()).last().asString().endsWith("로 결제하기");
        assertThat(c.hints()).last().asString().startsWith("결제 화면에서 ");
        GeneratedMissionResponse practice = extraMissionGenerator.generateAirport(id, false);
        assertThat(finish(id, practice, answerOf(practice)).credit()).isNull();
        // 공항은 미션이 정한 본인 확인 방법(여권·예약번호·전자항공권)과 다르게 하면 안 된다.
        GeneratedMissionResponse air = extraMissionGenerator.generateAirport(id, true);
        String right = answerOf(air);
        String otherMethod = right.endsWith("|passport") ? right.replace("|passport", "|booking")
                : right.substring(0, right.lastIndexOf('|')) + "|passport";
        assertThat(finish(id, air, otherMethod).credit()).isNull();

        assertThat(balance(id)).isZero();
        // 결제 수단을 보내지 않는 예전 앱의 답(마지막 칸이 없는 글)은 그대로 받아 준다.
        assertThat(finish(id, c, rightMovie.substring(0, rightMovie.lastIndexOf('|'))).credit())
                .isEqualTo("EARNED");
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
