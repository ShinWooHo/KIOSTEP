package com.example.kiostep.member.service;

import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.dto.LoginRequest;
import com.example.kiostep.member.dto.MemberResponse;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

/**
 * 회원 서비스.
 * F-M01 회원가입 / F-M02 로그인.
 */
@Service
@RequiredArgsConstructor
public class MemberService {

    private final MemberRepository memberRepository;
    private final BCryptPasswordEncoder passwordEncoder = new BCryptPasswordEncoder();

    /** F-M01 회원가입. 아이디가 겹치면 409. */
    @Transactional
    public MemberResponse signup(SignupRequest request) {
        String loginId = request.loginId().trim();
        if (memberRepository.existsByLoginId(loginId)) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT, "이미 쓰고 있는 아이디예요. 다른 아이디로 정해 주세요.");
        }
        Member member = new Member(
                loginId,
                passwordEncoder.encode(request.password()),
                request.name().trim(),
                request.birthYear());
        return MemberResponse.from(memberRepository.save(member));
    }

    /** F-M02 로그인. 아이디가 없거나 비밀번호가 다르면 401(어느 쪽인지 알려주지 않는다). */
    @Transactional(readOnly = true)
    public MemberResponse login(LoginRequest request) {
        return memberRepository.findByLoginId(request.loginId().trim())
                .filter(m -> passwordEncoder.matches(request.password(), m.getPasswordHash()))
                .map(MemberResponse::from)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "아이디 또는 비밀번호가 맞지 않아요."));
    }
}
