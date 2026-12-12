package com.example.kiostep.mission.service;

import com.example.kiostep.mission.domain.MissionResult;
import com.example.kiostep.mission.domain.MissionStepLog;
import com.example.kiostep.mission.dto.MissionStatsResponse;
import com.example.kiostep.mission.dto.MissionStatsResponse.Attempt;
import com.example.kiostep.mission.dto.MissionStatsResponse.InputStat;
import com.example.kiostep.mission.dto.MissionStatsResponse.ReasonCount;
import com.example.kiostep.mission.dto.MissionStatsResponse.StepStat;
import com.example.kiostep.mission.dto.MissionStatsResponse.Summary;
import com.example.kiostep.mission.dto.MissionStatsResponse.Week;
import com.example.kiostep.mission.repository.MissionResultRepository;
import com.example.kiostep.mission.repository.MissionStepLogRepository;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * F-MS04 미션 통계. 한 회원의 기록을 모두 읽어서 화면에 보여 줄 숫자로 묶는다.
 */
@Service
@RequiredArgsConstructor
public class MissionStatsService {

    private final MissionResultRepository resultRepository;
    private final MissionStepLogRepository stepLogRepository;

    /** businessType이 null이면 모든 업종을 합친다. */
    @Transactional(readOnly = true)
    public MissionStatsResponse getStats(Long memberId, String businessType) {
        // 오래된 기록부터 늘어놓는다.
        List<MissionResult> results = resultRepository.findByMemberIdOrderByIdDesc(memberId)
                .stream()
                .filter(r -> businessType == null || businessType.equals(r.getBusinessType()))
                .sorted(Comparator.comparing(MissionResult::getId))
                .toList();
        List<MissionStepLog> logs = logsOf(results,
                stepLogRepository.findByMissionResultMemberId(memberId));

        return new MissionStatsResponse(
                summary(results),
                recent(results),
                weekly(results),
                steps(logs),
                failReasons(results),
                List.of(byInput("VOICE", results, logs), byInput("TOUCH", results, logs)));
    }

    /** results에 속한 단계 기록만 고른다. */
    private List<MissionStepLog> logsOf(List<MissionResult> results, List<MissionStepLog> logs) {
        Set<Long> ids = results.stream().map(MissionResult::getId).collect(Collectors.toSet());
        return logs.stream().filter(l -> ids.contains(l.getMissionResult().getId())).toList();
    }

    private Summary summary(List<MissionResult> results) {
        int success = (int) results.stream().filter(MissionResult::isSuccess).count();
        double avgSec = results.stream().mapToInt(MissionResult::getElapsedSec).average().orElse(0);
        return new Summary(results.size(), success, (int) Math.round(avgSec));
    }

    /** 최근 10번, 오래된 것부터. */
    private List<Attempt> recent(List<MissionResult> results) {
        return results.subList(Math.max(0, results.size() - 10), results.size()).stream()
                .map(r -> new Attempt(r.getElapsedSec(), r.isSuccess(),
                        r.getCreatedAt() == null ? null : r.getCreatedAt().toLocalDate(),
                        r.getBusinessType()))
                .toList();
    }

    /** 최근 4주. 주는 월요일부터 일요일까지. */
    private List<Week> weekly(List<MissionResult> results) {
        Map<LocalDate, List<MissionResult>> byWeek = results.stream()
                .filter(r -> r.getCreatedAt() != null)
                .collect(Collectors.groupingBy(
                        r -> r.getCreatedAt().toLocalDate().with(DayOfWeek.MONDAY),
                        TreeMap::new, Collectors.toList()));
        List<Week> weeks = byWeek.entrySet().stream()
                .map(e -> new Week(e.getKey(), e.getValue().size(),
                        (int) e.getValue().stream().filter(MissionResult::isSuccess).count()))
                .toList();
        return weeks.subList(Math.max(0, weeks.size() - 4), weeks.size());
    }

    /** 단계 이름별로 묶는다. 순서는 단계 번호 순. */
    private List<StepStat> steps(List<MissionStepLog> logs) {
        Map<String, List<MissionStepLog>> byName = logs.stream()
                .sorted(Comparator.comparingInt(MissionStepLog::getStepOrder))
                .collect(Collectors.groupingBy(MissionStepLog::getStepName,
                        LinkedHashMap::new, Collectors.toList()));
        return byName.entrySet().stream()
                .map(e -> {
                    List<MissionStepLog> list = e.getValue();
                    double avgMs = list.stream()
                            .mapToInt(MissionStepLog::getDurationMs).average().orElse(0);
                    int mistakes = list.stream().mapToInt(MissionStepLog::getMistakeCount).sum();
                    // 초 단위, 소수 첫째 자리까지
                    return new StepStat(e.getKey(), list.size(),
                            Math.round(avgMs / 100) / 10.0, mistakes);
                })
                .toList();
    }

    /** 실패 이유는 한 줄에 하나씩 센다. 많이 나온 것부터 5개. */
    private List<ReasonCount> failReasons(List<MissionResult> results) {
        Map<String, Long> counts = results.stream()
                .filter(r -> !r.isSuccess() && r.getFailReason() != null)
                .flatMap(r -> r.getFailReason().lines())
                .map(String::strip)
                .filter(s -> !s.isEmpty())
                .collect(Collectors.groupingBy(s -> s, Collectors.counting()));
        return counts.entrySet().stream()
                .sorted(Map.Entry.<String, Long>comparingByValue().reversed())
                .limit(5)
                .map(e -> new ReasonCount(e.getKey(), e.getValue().intValue()))
                .toList();
    }

    /** 한 입력 방식만 모아서. 그 방식으로 한 적이 없으면 숫자가 모두 0이다. */
    private InputStat byInput(String mode, List<MissionResult> results,
                              List<MissionStepLog> logs) {
        List<MissionResult> mine = results.stream()
                .filter(r -> mode.equals(r.getInputMode())).toList();
        List<MissionStepLog> myLogs = logsOf(mine, logs);
        Summary s = summary(mine);
        int mistakes = myLogs.stream().mapToInt(MissionStepLog::getMistakeCount).sum();
        int voiceRetry = myLogs.stream()
                .mapToInt(l -> Math.max(0, l.getVoiceTry() - l.getVoiceOk())).sum();
        return new InputStat(mode, s.total(), s.success(), s.avgSec(),
                mistakes, voiceRetry, steps(myLogs));
    }
}