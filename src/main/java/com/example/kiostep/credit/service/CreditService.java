package com.example.kiostep.credit.service;

import com.example.kiostep.credit.domain.CreditEntry;
import com.example.kiostep.credit.domain.CreditType;
import com.example.kiostep.credit.domain.ShopProduct;
import com.example.kiostep.credit.dto.CreditResponse;
import com.example.kiostep.credit.dto.ShopDtos;
import com.example.kiostep.credit.repository.CreditEntryRepository;
import com.example.kiostep.face.service.FaceAgeService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.concurrent.ThreadLocalRandom;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

/**
 * 크레딧 서비스.
 * F-CR01 내 크레딧 / F-CR02 오늘의 미션 크레딧(하루 한 번) / F-CR03 크레딧샵 교환.
 * 크레딧은 나이 확인이 유효한 회원만 쌓고 쓸 수 있다(F-A02).
 */
@Service
public class CreditService {

    /** 오늘의 미션 크레딧을 주려고 했을 때의 결과. */
    public enum Reward {
        /** 크레딧을 줬다 */
        EARNED,
        /** 오늘은 이미 받았다 */
        ALREADY_TODAY,
        /** 나이 확인이 안 됐거나 기한이 지나 주지 못했다 */
        NOT_VERIFIED
    }

    private final CreditEntryRepository creditEntryRepository;
    private final MemberRepository memberRepository;
    private final int dailyMissionCredit;
    private final int verifyValidDays;
    private final int creditMinAge;

    public CreditService(CreditEntryRepository creditEntryRepository,
                         MemberRepository memberRepository,
                         @Value("${credit.daily-mission:100}") int dailyMissionCredit,
                         @Value("${face.verify-valid-days:7}") int verifyValidDays,
                         @Value("${face.credit-min-age:50}") int creditMinAge) {
        this.creditEntryRepository = creditEntryRepository;
        this.memberRepository = memberRepository;
        this.dailyMissionCredit = dailyMissionCredit;
        this.verifyValidDays = verifyValidDays;
        this.creditMinAge = creditMinAge;
    }

    /** 오늘의 미션 한 번에 주는 크레딧. */
    public int dailyMissionCredit() {
        return dailyMissionCredit;
    }

    /** F-CR01 가진 크레딧과 기록. */
    @Transactional(readOnly = true)
    public CreditResponse getCredit(Long memberId) {
        Member member = find(memberId);
        return new CreditResponse(
                creditEntryRepository.balanceOf(member.getId()),
                creditEntryRepository.findByMemberIdOrderByIdDesc(member.getId())
                        .stream().map(CreditResponse.Entry::from).toList());
    }

    /**
     * F-CR02 오늘의 미션을 해낸 회원에게 크레딧을 준다. 하루에 한 번만 준다.
     * 미션을 정말 해냈는지는 부르는 쪽(미션 서비스)이 확인하고 부른다.
     */
    @Transactional
    public Reward rewardDailyMission(Long memberId) {
        // 같은 회원의 요청이 겹쳐도 두 번 주지 않도록 회원을 잠그고 본다.
        Member member = memberRepository.findForUpdate(memberId)
                .orElseThrow(() -> new IllegalArgumentException("없는 회원입니다: " + memberId));
        LocalDateTime startOfToday = LocalDate.now().atStartOfDay();
        if (creditEntryRepository.existsByMemberIdAndTypeAndCreatedAtGreaterThanEqual(
                memberId, CreditType.MISSION, startOfToday)) {
            return Reward.ALREADY_TODAY;
        }
        // 크레딧은 출생연도로 센 실제 나이가 50세 이상인 회원만 쌓는다.
        // (예전 기준으로 나이 확인을 받은 더 어린 회원도 여기서 막는다.)
        Integer realAge = FaceAgeService.realAge(member.getBirthYear());
        if (realAge == null || realAge < creditMinAge
                || !member.isAgeValid(LocalDateTime.now(), verifyValidDays)) {
            return Reward.NOT_VERIFIED;
        }
        creditEntryRepository.save(new CreditEntry(
                member, dailyMissionCredit, CreditType.MISSION, "오늘의 미션", null));
        return Reward.EARNED;
    }

    /** F-CR03 크레딧샵에서 바꿀 수 있는 교환권 목록. */
    public List<ShopDtos.Product> getProducts() {
        return Arrays.stream(ShopProduct.values()).map(ShopDtos.Product::from).toList();
    }

    /**
     * F-CR03 크레딧을 교환권으로 바꾼다. 크레딧이 모자라거나 나이 확인이 유효하지 않으면 바꿀 수 없다.
     * 교환권 번호는 시연용으로 만든 가짜 번호다.
     */
    @Transactional
    public ShopDtos.ExchangeResponse exchange(ShopDtos.ExchangeRequest request) {
        ShopProduct product = ShopProduct.find(request.productId())
                .orElseThrow(() -> new IllegalArgumentException(
                        "없는 교환권입니다: " + request.productId()));
        // 가진 것보다 많이 쓰지 못하도록 회원을 잠그고 남은 크레딧을 본다.
        Member member = memberRepository.findForUpdate(request.memberId())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "회원을 찾지 못했어요."));
        if (!member.isAgeValid(LocalDateTime.now(), verifyValidDays)) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN, "얼굴로 나이를 확인한 뒤에 바꿀 수 있어요.");
        }
        int balance = creditEntryRepository.balanceOf(member.getId());
        if (balance < product.cost()) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "크레딧이 " + (product.cost() - balance) + " 모자라요.");
        }
        String code = voucherCode();
        creditEntryRepository.save(new CreditEntry(
                member, -product.cost(), CreditType.EXCHANGE, product.label(), code));
        return new ShopDtos.ExchangeResponse(
                product.label(), product.cost(), code, balance - product.cost());
    }

    /** 예: KS-4821-0937-5560 */
    private static String voucherCode() {
        ThreadLocalRandom random = ThreadLocalRandom.current();
        return "KS-%04d-%04d-%04d".formatted(
                random.nextInt(10_000), random.nextInt(10_000), random.nextInt(10_000));
    }

    private Member find(Long memberId) {
        return memberRepository.findById(memberId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "회원을 찾지 못했어요."));
    }
}
