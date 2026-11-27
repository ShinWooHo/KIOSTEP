package com.example.kiostep.mission.dto;

import com.example.kiostep.mission.domain.MissionResult;
import java.time.LocalDateTime;

/** F-MS01 저장된 미션 결과. */
public record MissionResultResponse(
        Long resultId,
        Long memberId,
        String missionId,
        String businessType,
        boolean success,
        int elapsedSec,
        String failReason,
        Long cafeOrderId,
        String inputMode,
        LocalDateTime createdAt
) {
    public static MissionResultResponse from(MissionResult r) {
        return new MissionResultResponse(
                r.getId(),
                r.getMember() == null ? null : r.getMember().getId(),
                r.getMissionId(),
                r.getBusinessType(),
                r.isSuccess(),
                r.getElapsedSec(),
                r.getFailReason(),
                r.getCafeOrder() == null ? null : r.getCafeOrder().getId(),
                r.getInputMode(),
                r.getCreatedAt());
    }
}
