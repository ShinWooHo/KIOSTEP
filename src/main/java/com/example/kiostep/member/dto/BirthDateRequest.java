package com.example.kiostep.member.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Past;
import java.time.LocalDate;

/** 가입 직후 생년월일을 고칠 때(얼굴 확인에서 '생년월일 고치기'). */
public record BirthDateRequest(
        @NotNull(message = "생년월일을 입력해 주세요.")
        @Past(message = "생년월일을 다시 확인해 주세요.")
        LocalDate birthDate
) {}
