package com.example.kiostep.member.service;

import com.example.kiostep.credit.repository.CreditEntryRepository;
import com.example.kiostep.face.dto.AgeVerifyResponse;
import com.example.kiostep.face.service.FaceAgeService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.dto.BirthDateRequest;
import com.example.kiostep.member.dto.LoginRequest;
import com.example.kiostep.member.dto.MemberResponse;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.repository.MemberRepository;
import java.time.LocalDateTime;
import org.hibernate.exception.ConstraintViolationException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

/**
 * 회원 서비스.
 * F-M01 회원가입 / F-M02 로그인 / F-M03 내 정보 / F-A01 얼굴로 나이 확인 / F-A02 일주일마다 다시 확인.
 */
@Service
public class MemberService {

    private final MemberRepository memberRepository;
    private final CreditEntryRepository creditEntryRepository;
    private final FaceAgeService faceAgeService;
    private final int verifyValidDays;
    private final BCryptPasswordEncoder passwordEncoder = new BCryptPasswordEncoder();

    public MemberService(MemberRepository memberRepository,
                         CreditEntryRepository creditEntryRepository,
                         FaceAgeService faceAgeService,
                         @Value("${face.verify-valid-days:7}") int verifyValidDays) {
        this.memberRepository = memberRepository;
        this.creditEntryRepository = creditEntryRepository;
        this.faceAgeService = faceAgeService;
        this.verifyValidDays = verifyValidDays;
    }

    @Transactional(readOnly = true)
    public boolean isLoginIdAvailable(String loginId) {
        String id = loginId.trim();
        if (id.length() < 4 || id.length() > 30 || id.isBlank()) {
            throw new IllegalArgumentException("아이디는 4~30자로 정해 주세요.");
        }
        return !memberRepository.existsByLoginId(id);
    }

    private ResponseStatusException duplicateLoginId() {
        return new ResponseStatusException(
                HttpStatus.CONFLICT, "이미 쓰고 있는 아이디예요. 다른 아이디로 정해 주세요.");
    }

    /** F-M01 회원가입. 아이디가 겹치면 409. */
    @Transactional
    public MemberResponse signup(SignupRequest request) {
        String loginId = request.loginId().trim();
        if (!isLoginIdAvailable(loginId)) {
            throw duplicateLoginId();
        }
        String hash = passwordEncoder.encode(request.password());
        String name = request.name().trim();
        Member member = request.birthDate() != null
                ? new Member(loginId, hash, name, request.birthDate())
                : new Member(loginId, hash, name, request.birthYear());
        try {
            memberRepository.saveAndFlush(member);
        } catch (DataIntegrityViolationException e) {
            if (e.getCause() instanceof ConstraintViolationException violation
                    && violation.getKind() == ConstraintViolationException.ConstraintKind.UNIQUE) {
                throw duplicateLoginId();
            }
            throw e;
        }
        return toResponse(member);
    }

    /** F-M02 로그인. 아이디가 없거나 비밀번호가 다르면 401(어느 쪽인지 알려주지 않는다). */
    @Transactional(readOnly = true)
    public MemberResponse login(LoginRequest request) {
        return memberRepository.findByLoginId(request.loginId().trim())
                .filter(m -> passwordEncoder.matches(request.password(), m.getPasswordHash()))
                .map(this::toResponse)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "아이디 또는 비밀번호가 맞지 않아요."));
    }

    /** F-M03 내 정보. 앱이 크레딧과 나이 확인 상태를 새로 읽을 때 쓴다. */
    @Transactional(readOnly = true)
    public MemberResponse getMember(Long memberId) {
        return toResponse(find(memberId));
    }

    /**
     * 가입 직후 생년월일을 고친다. 얼굴 확인이 맞지 않았는데 생년월일을 잘못 적었을 수 있을 때 쓴다.
     * 출생연도가 바뀌므로 나이 확인은 다시 받아야 한다.
     */
    @Transactional
    public MemberResponse changeBirthDate(Long memberId, BirthDateRequest request) {
        Member member = find(memberId);
        member.changeBirthDate(request.birthDate());
        return toResponse(member);
    }

    /**
     * F-A01 얼굴 사진이 회원의 출생연도와 맞는지 확인한다. 맞으면 크레딧을 쌓을 수 있는 회원으로 표시한다.
     * 맞지 않거나 얼굴을 못 찾아도 오류는 아니다(가입은 그대로, 크레딧만 못 쌓는다). 다시 해 볼 수 있다.
     * 얼굴을 찾았으면 어림한 나이를 회원에 남긴다(맞지 않았어도. 허용 폭을 조정할 때 본다).
     * F-A02 맞을 때마다 확인한 때를 새로 적어, 그때부터 다시 일주일 동안 유효하다.
     * AI 답을 기다리는 동안 DB 연결을 잡고 있지 않도록 트랜잭션으로 묶지 않는다.
     */
    public AgeVerifyResponse verifyAge(Long memberId, byte[] image) {
        Member member = find(memberId);
        AgeVerifyResponse result = faceAgeService.verify(image, member.getBirthYear());
        if (result.estimatedAge() != null) {
            member.recordEstimatedAge(result.estimatedAge());
            if (result.ageVerified()) {
                member.confirmAge();
            }
            memberRepository.save(member);
        }
        return result;
    }

    private Member find(Long memberId) {
        return memberRepository.findById(memberId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "회원을 찾지 못했어요."));
    }

    private MemberResponse toResponse(Member member) {
        LocalDateTime now = LocalDateTime.now();
        return MemberResponse.of(
                member,
                member.isAgeValid(now, verifyValidDays),
                member.isAgeExpired(now, verifyValidDays),
                creditEntryRepository.balanceOf(member.getId()));
    }
}
