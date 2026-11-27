package com.example.kiostep.mission.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;

import java.util.List;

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
        Long cafeOrderId,
        @Pattern(regexp = "VOICE|TOUCH") String inputMode,
        @Valid @Size(max = 30) List<Step> steps
) {

    /** 단계 기록 없이 저장할 때(예전 앱, 테스트). */
    public MissionResultRequest(Long memberId, String missionId, String businessType,
                                Boolean success, int elapsedSec, String failReason,
                                Long cafeOrderId) {
        this(memberId, missionId, businessType, success, elapsedSec, failReason,
                cafeOrderId, null, null);
    }

    /** 한 단계의 기록. */
    public record Step(
            @NotBlank @Size(max = 20) String name,
            @Min(0) int durationMs,
            @Min(0) int mistakeCount,
            @Min(0) int touchCount,
            @Min(0) int voiceTry,
            @Min(0) int voiceOk
    ) {}
}
