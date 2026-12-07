package com.example.kiostep.mission.repository;

import com.example.kiostep.mission.domain.MissionStepLog;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;

public interface MissionStepLogRepository extends JpaRepository<MissionStepLog, Long> {

    /**
     * 한 회원의 모든 단계 기록 (4단계 통계용)
     */
    List<MissionStepLog> findByMissionResultMemberId(Long memberId);

    /** F-MS02 여러 미션 기록의 단계 기록을 한 번에, 단계 순서대로. */
    List<MissionStepLog> findByMissionResultIdInOrderByStepOrderAsc(Collection<Long> resultIds);
}