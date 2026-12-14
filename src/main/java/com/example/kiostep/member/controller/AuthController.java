package com.example.kiostep.member.controller;

import com.example.kiostep.member.dto.BirthDateRequest;
import com.example.kiostep.member.dto.LoginRequest;
import com.example.kiostep.member.dto.MemberResponse;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.service.MemberService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 회원가입·로그인·내 정보 API. */
@Tag(name = "Auth", description = "회원가입·로그인·내 정보")
@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class AuthController {

    private final MemberService memberService;

    @Operation(summary = "회원가입 아이디 중복 확인")
    @GetMapping("/auth/check-id")
    public Map<String, Boolean> checkLoginId(@RequestParam String loginId) {
        return Map.of("available", memberService.isLoginIdAvailable(loginId));
    }

    /** F-M01 회원가입 */
    @Operation(summary = "회원가입")
    @PostMapping("/auth/signup")
    @ResponseStatus(HttpStatus.CREATED)
    public MemberResponse signup(@Valid @RequestBody SignupRequest request) {
        return memberService.signup(request);
    }

    /** F-M02 로그인 */
    @Operation(summary = "로그인")
    @PostMapping("/auth/login")
    public MemberResponse login(@Valid @RequestBody LoginRequest request) {
        return memberService.login(request);
    }

    /** F-M03 내 정보(가진 크레딧, 나이 확인이 유효한지) */
    @Operation(summary = "내 정보(크레딧·나이 확인 상태)")
    @GetMapping("/members/{memberId}")
    public MemberResponse member(@PathVariable Long memberId) {
        return memberService.getMember(memberId);
    }

    /** 가입 직후 생년월일 고치기(얼굴이 맞지 않았는데 생년월일을 잘못 적었을 때). 나이 확인은 다시 받는다. */
    @Operation(summary = "생년월일 고치기")
    @PutMapping("/members/{memberId}/birth-date")
    public MemberResponse changeBirthDate(@PathVariable Long memberId,
                                          @Valid @RequestBody BirthDateRequest request) {
        return memberService.changeBirthDate(memberId, request);
    }
}
