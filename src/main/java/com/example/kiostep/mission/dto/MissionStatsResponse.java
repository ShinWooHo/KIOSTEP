package com.example.kiostep.mission.dto;

import java.time.LocalDate;
import java.util.List;

/**
 * F-MS04 내 미션 통계.
 * summary: 요약 / recent: 최근 10번(오래된 것부터) / weekly: 최근 4주
 * steps: 단계별 / failReasons: 자주 나온 실패 이유 / byInput: 말로(VOICE) vs 버튼으로(TOUCH)
 */
public record MissionStatsResponse(
        Summary summary,
        List<Attempt> recent,
        List<Week> weekly,
        List<StepStat> steps,
        List<ReasonCount> failReasons,
        List<InputStat> byInput
) {
    /** 도전 횟수, 성공 횟수, 평균 걸린 시간(초). */
    public record Summary(int total, int success, int avgSec) {}

    /** 도전 한 번. */
    public record Attempt(int elapsedSec, boolean success, LocalDate date) {}

    /** 한 주(그 주 월요일)의 도전 횟수와 성공 횟수. */
    public record Week(LocalDate weekStart, int total, int success) {}

    /** 한 단계의 기록 수, 평균 시간(초), 실수 합계. */
    public record StepStat(String name, int tries, double avgSec, int mistakes) {}

    /** 실패 이유와 나온 횟수. */
    public record ReasonCount(String reason, int count) {}

    /** 입력 방식별 기록. voiceRetry: 다시 말해야 했던 횟수. */
    public record InputStat(String mode, int total, int success, int avgSec,
                            int mistakes, int voiceRetry, List<StepStat> steps) {}
}