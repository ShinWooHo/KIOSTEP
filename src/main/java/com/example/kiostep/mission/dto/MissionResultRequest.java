package com.example.kiostep.mission.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * F-MS01 미션 결과 저장 요청.
 * memberId: 로그인한 회원 번호(없으면 null)
 * cafeOrderId: 이 미션에서 만든 카페 주문 번호(없으면 null)
 */
public record MissionResultRequest(
        Long memberId,
        @NotBlank @Size(max = 30) String missionId,
        @NotBlank @Size(max = 20) String businessType,
        @NotNull Boolean success,
        @Min(0) int elapsedSec,
        @Size(max = 500) String failReason,
        Long cafeOrderId
) {}
