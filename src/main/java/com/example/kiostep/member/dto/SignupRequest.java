package com.example.kiostep.member.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Past;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;

/** F-M01 회원가입 요청. birthYear는 얼굴로 나이를 확인(F-A01)할 때 견줄 값이라 꼭 받는다. */
public record SignupRequest(
        @NotBlank(message = "아이디를 입력해 주세요.")
        @Size(min = 4, max = 30, message = "아이디는 4~30자로 정해 주세요.")
        String loginId,

        @NotBlank(message = "비밀번호를 입력해 주세요.")
        @Size(min = 4, max = 50, message = "비밀번호는 4~50자로 정해 주세요.")
        String password,

        @NotBlank(message = "이름을 입력해 주세요.")
        @Size(max = 30, message = "이름은 30자까지 쓸 수 있어요.")
        String name,

        @NotNull(message = "출생연도를 입력해 주세요.")
        @Min(value = 1900, message = "출생연도를 다시 확인해 주세요.")
        @Max(value = 2100, message = "출생연도를 다시 확인해 주세요.")
        Integer birthYear,

        /** 생년월일(주민등록번호 앞자리). 예전 앱은 보내지 않는다. 있으면 출생연도는 이 값의 해를 쓴다. */
        @Past(message = "생년월일을 다시 확인해 주세요.")
        LocalDate birthDate
) {
    /** 출생연도만 받던 예전 모양(테스트). */
    public SignupRequest(String loginId, String password, String name, Integer birthYear) {
        this(loginId, password, name, birthYear, null);
    }

    public SignupRequest {
        if (loginId != null) loginId = loginId.trim();
    }
}
