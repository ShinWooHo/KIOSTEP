package com.example.kiostep.mission.dto;

import com.example.kiostep.mission.domain.MissionResult;
import com.example.kiostep.mission.domain.MissionStepLog;
import java.time.LocalDateTime;
import java.util.List;

/**
 * F-MS01 저장된 미션 결과. F-MS02 기록 목록도 이 모양으로 내려간다.
 *
 * @param missionTitle 미션 제목. 예전 기록이면 null
 * @param missionGoal  미션 목표 문장. 예전 기록이면 null
 * @param placeName    미션을 한 가게(예: 버거킹). 가게가 따로 없는 업종이거나 예전 기록이면 null
 * @param createdAt    미션을 끝낸 날짜와 시간
 * @param credit       F-CR02 크레딧이 걸린 오늘의 미션을 해냈을 때만 값이 있다.
 *                     EARNED(받음) | ALREADY_TODAY(오늘은 이미 받음) | NOT_VERIFIED(나이 확인이 안 돼 못 받음)
 * @param creditEarned 이번에 받은 크레딧. 못 받았으면 0
 * @param steps        단계별 기록(1단계부터). 기록 목록에서만 채우고, 저장 응답에서는 빈 목록
 */
public record MissionResultResponse(
        Long resultId,
        Long memberId,
        String missionId,
        String businessType,
        String missionTitle,
        String missionGoal,
        String placeName,
        boolean success,
        int elapsedSec,
        String failReason,
        Long cafeOrderId,
        String inputMode,
        LocalDateTime createdAt,
        String credit,
        int creditEarned,
        List<Step> steps
) {

    /** 한 단계의 기록. */
    public record Step(
            int order,
            String name,
            int durationMs,
            int mistakeCount,
            int touchCount,
            int voiceTry,
            int voiceOk
    ) {
        public static Step from(MissionStepLog s) {
            return new Step(s.getStepOrder(), s.getStepName(), s.getDurationMs(),
                    s.getMistakeCount(), s.getTouchCount(), s.getVoiceTry(), s.getVoiceOk());
        }
    }

    public static MissionResultResponse from(MissionResult r) {
        return from(r, List.of(), null, 0);
    }

    public static MissionResultResponse from(MissionResult r, List<MissionStepLog> steps) {
        return from(r, steps, null, 0);
    }

    public static MissionResultResponse from(MissionResult r, String credit, int creditEarned) {
        return from(r, List.of(), credit, creditEarned);
    }

    public static MissionResultResponse from(MissionResult r, List<MissionStepLog> steps,
                                             String credit, int creditEarned) {
        return new MissionResultResponse(
                r.getId(),
                r.getMember() == null ? null : r.getMember().getId(),
                r.getMissionId(),
                r.getBusinessType(),
                r.getMissionTitle(),
                r.getMissionGoal(),
                r.getPlaceName(),
                r.isSuccess(),
                r.getElapsedSec(),
                r.getFailReason(),
                r.getCafeOrder() == null ? null : r.getCafeOrder().getId(),
                r.getInputMode(),
                r.getCreatedAt(),
                credit,
                creditEarned,
                steps.stream().map(Step::from).toList());
    }
}