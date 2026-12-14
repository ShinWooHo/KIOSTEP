package com.example.kiostep.member.dto;

import com.example.kiostep.member.domain.Member;
import java.time.LocalDate;

/**
 * 회원가입·로그인·내 정보 응답. 비밀번호(해시)는 절대 내보내지 않는다.
 *
 * @param ageVerified      지금 나이 확인이 유효한지(확인한 지 일주일 안). 유효해야 크레딧을 쌓는다
 * @param ageVerifyExpired 확인한 적은 있지만 기한이 지나 다시 확인해야 하는지
 * @param credit           지금 가진 크레딧
 */
public record MemberResponse(
        Long memberId,
        String loginId,
        String name,
        Integer birthYear,
        LocalDate birthDate,
        boolean ageVerified,
        boolean ageVerifyExpired,
        int credit
) {
    public static MemberResponse of(Member member, boolean ageValid, boolean ageExpired, int credit) {
        return new MemberResponse(
                member.getId(), member.getLoginId(), member.getName(), member.getBirthYear(), member.getBirthDate(),
                ageValid, ageExpired, credit);
    }
}
