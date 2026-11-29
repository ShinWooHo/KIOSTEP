package com.example.kiostep.mission.dto;

import com.example.kiostep.mission.domain.MissionResult;
import java.time.LocalDateTime;

/**
 * F-MS01 저장된 미션 결과.
 *
 * @param credit       F-CR02 크레딧이 걸린 오늘의 미션을 해냈을 때만 값이 있다.
 *                     EARNED(받음) | ALREADY_TODAY(오늘은 이미 받음) | NOT_VERIFIED(나이 확인이 안 돼 못 받음)
 * @param creditEarned 이번에 받은 크레딧. 못 받았으면 0
 */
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
        LocalDateTime createdAt,
        String credit,
        int creditEarned
) {
    public static MissionResultResponse from(MissionResult r) {
        return from(r, null, 0);
    }

    public static MissionResultResponse from(MissionResult r, String credit, int creditEarned) {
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
                r.getCreatedAt(),
                credit,
                creditEarned);
    }
}
