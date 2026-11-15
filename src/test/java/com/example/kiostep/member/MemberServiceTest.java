package com.example.kiostep.member;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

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
import org.springframework.web.server.ResponseStatusException;

/**
 * 회원 서비스 테스트.
 * F-M01 회원가입 / F-M02 로그인.
 */
@SpringBootTest
class MemberServiceTest {

    @Autowired
    MemberService memberService;

    @Autowired
    MemberRepository memberRepository;

    @Test
    void F_M01_가입하면_DB에_저장되고_비밀번호는_해시로_들어간다() {
        MemberResponse res = memberService.signup(
                new SignupRequest("signup01", "pw1234", "김영희", 1955));

        Member saved = memberRepository.findByLoginId("signup01").orElseThrow();
        assertThat(res.memberId()).isEqualTo(saved.getId());
        assertThat(saved.getName()).isEqualTo("김영희");
        assertThat(saved.getBirthYear()).isEqualTo(1955);
        assertThat(saved.getPasswordHash()).isNotEqualTo("pw1234").startsWith("$2");
    }

    @Test
    void F_M01_같은_아이디로는_다시_가입할_수_없다() {
        memberService.signup(new SignupRequest("dup01", "pw1234", "김철수", null));

        assertThatThrownBy(() -> memberService.signup(
                new SignupRequest("dup01", "other99", "박철수", null)))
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
        memberService.signup(new SignupRequest("login02", "pw1234", "최영수", null));

        assertThatThrownBy(() -> memberService.login(new LoginRequest("login02", "wrong")))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                        e -> assertThat(e.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED));
        assertThatThrownBy(() -> memberService.login(new LoginRequest("nobody", "pw1234")))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                        e -> assertThat(e.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED));
    }
}
