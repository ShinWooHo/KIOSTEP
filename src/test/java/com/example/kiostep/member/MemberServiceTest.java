package com.example.kiostep.member;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

import com.example.kiostep.face.dto.AgeVerifyResponse;
import com.example.kiostep.face.service.FaceAgeService;
import com.example.kiostep.member.controller.AuthController;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.dto.LoginRequest;
import com.example.kiostep.member.dto.MemberResponse;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.member.service.MemberService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.web.server.ResponseStatusException;

/**
 * 회원 서비스 테스트.
 * F-M01 회원가입 / F-M02 로그인 / F-A01 얼굴로 나이 확인(AI는 가짜).
 */
@SpringBootTest
class MemberServiceTest {

    @Autowired
    MemberService memberService;

    @Autowired
    AuthController authController;

    @Test
    void loginIdCheckMatchesSignupAndDoesNotReserveTheId() {
        assertThat(authController.checkLoginId("  free123  ")).containsEntry("available", true);
        memberService.signup(new SignupRequest(" free123 ", "pw1234", "김영희", 1955));
        assertThat(authController.checkLoginId("free123")).containsEntry("available", false);
        assertThatThrownBy(() -> authController.checkLoginId("  ab "))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Autowired
    MemberRepository memberRepository;

    @MockitoBean
    FaceAgeService faceAgeService;

    @Test
    void F_M01_가입하면_DB에_저장되고_비밀번호는_해시로_들어간다() {
        MemberResponse res = memberService.signup(
                new SignupRequest("signup01", "pw1234", "김영희", 1955));

        Member saved = memberRepository.findByLoginId("signup01").orElseThrow();
        assertThat(res.memberId()).isEqualTo(saved.getId());
        assertThat(saved.getName()).isEqualTo("김영희");
        assertThat(saved.getBirthYear()).isEqualTo(1955);
        assertThat(saved.getPasswordHash()).isNotEqualTo("pw1234").startsWith("$2");
        assertThat(res.ageVerified()).isFalse(); // 얼굴로 확인하기 전에는 크레딧을 쌓을 수 없다
    }

    @Test
    void F_M01_같은_아이디로는_다시_가입할_수_없다() {
        memberService.signup(new SignupRequest("dup01", "pw1234", "김철수", 1950));

        assertThatThrownBy(() -> memberService.signup(
                new SignupRequest("dup01", "other99", "박철수", 1950)))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                        e -> assertThat(e.getStatusCode()).isEqualTo(HttpStatus.CONFLICT));
    }

    @Test
    void F_M02_가입한_아이디와_비밀번호로_로그인된다() {
        memberService.signup(new SignupRequest("login01", "pw1234", "이순자", 1950));

        MemberResponse res = memberService.login(new LoginRequest("login01", "pw1234"));

        assertThat(res.loginId()).isEqualTo("login01");
        assertThat(res.name()).isEqualTo("이순자");
    }

    @Test
    void F_M02_비밀번호가_다르거나_없는_아이디면_로그인되지_않는다() {
        memberService.signup(new SignupRequest("login02", "pw1234", "최영수", 1950));

        assertThatThrownBy(() -> memberService.login(new LoginRequest("login02", "wrong")))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                        e -> assertThat(e.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED));
        assertThatThrownBy(() -> memberService.login(new LoginRequest("nobody", "pw1234")))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                        e -> assertThat(e.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED));
    }

    @Test
    void F_A01_얼굴이_출생연도와_맞으면_확인된_회원으로_남는다() {
        Long id = memberService.signup(new SignupRequest("age01", "pw1234", "박정자", 1950)).memberId();
        when(faceAgeService.verify(any(), eq(1950))).thenReturn(new AgeVerifyResponse(true, 72, true, true));

        assertThat(memberService.verifyAge(id, new byte[] {1}).ageVerified()).isTrue();

        Member saved = memberRepository.findById(id).orElseThrow();
        assertThat(saved.isAgeVerified()).isTrue();
        assertThat(saved.getEstimatedAge()).isEqualTo(72);
        assertThat(memberService.login(new LoginRequest("age01", "pw1234")).ageVerified()).isTrue();
    }

    @Test
    void F_A01_맞지_않으면_가입은_그대로이고_확인만_안_되며_어림한_나이는_남는다() {
        Long id = memberService.signup(new SignupRequest("age02", "pw1234", "한영호", 1950)).memberId();
        when(faceAgeService.verify(any(), eq(1950))).thenReturn(new AgeVerifyResponse(true, 30, false, false));

        assertThat(memberService.verifyAge(id, new byte[] {1}).ageVerified()).isFalse();

        assertThat(memberRepository.findById(id).orElseThrow().getEstimatedAge()).isEqualTo(30);

        assertThat(memberService.login(new LoginRequest("age02", "pw1234")).ageVerified()).isFalse();
    }

    @Test
    void F_A01_얼굴을_못_찾으면_전에_남긴_나이와_확인은_그대로_둔다() {
        Long id = memberService.signup(new SignupRequest("age03", "pw1234", "오말순", 1950)).memberId();
        when(faceAgeService.verify(any(), eq(1950))).thenReturn(new AgeVerifyResponse(true, 72, true, true));
        memberService.verifyAge(id, new byte[] {1});
        when(faceAgeService.verify(any(), eq(1950)))
                .thenReturn(new AgeVerifyResponse(false, null, false, false));

        memberService.verifyAge(id, new byte[] {1});

        Member saved = memberRepository.findById(id).orElseThrow();
        assertThat(saved.isAgeVerified()).isTrue();
        assertThat(saved.getEstimatedAge()).isEqualTo(72);
    }

    @Test
    void F_A01_없는_회원이면_404() {
        assertThatThrownBy(() -> memberService.verifyAge(-1L, new byte[] {1}))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                        e -> assertThat(e.getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND));
    }
}
