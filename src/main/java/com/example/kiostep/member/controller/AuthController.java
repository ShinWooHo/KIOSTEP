package com.example.kiostep.member.controller;

import com.example.kiostep.member.dto.LoginRequest;
import com.example.kiostep.member.dto.MemberResponse;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.service.MemberService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 회원가입·로그인 API. */
@Tag(name = "Auth", description = "회원가입·로그인")
@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final MemberService memberService;

    /** F-M01 회원가입 */
    @Operation(summary = "회원가입")
    @PostMapping("/signup")
    @ResponseStatus(HttpStatus.CREATED)
    public MemberResponse signup(@Valid @RequestBody SignupRequest request) {
        return memberService.signup(request);
    }

    /** F-M02 로그인 */
    @Operation(summary = "로그인")
    @PostMapping("/login")
    public MemberResponse login(@Valid @RequestBody LoginRequest request) {
        return memberService.login(request);
    }
}
