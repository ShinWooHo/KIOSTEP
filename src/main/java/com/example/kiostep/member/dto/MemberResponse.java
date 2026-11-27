package com.example.kiostep.member.dto;

import com.example.kiostep.member.domain.Member;

/** 회원가입·로그인 응답. 비밀번호(해시)는 절대 내보내지 않는다. */
public record MemberResponse(
        Long memberId,
        String loginId,
        String name,
        Integer birthYear,
        boolean ageVerified
) {
    public static MemberResponse from(Member member) {
        return new MemberResponse(
                member.getId(), member.getLoginId(), member.getName(), member.getBirthYear(),
                member.isAgeVerified());
    }
}
