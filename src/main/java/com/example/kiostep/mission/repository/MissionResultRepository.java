package com.example.kiostep.mission.repository;

import com.example.kiostep.mission.domain.MissionResult;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MissionResultRepository extends JpaRepository<MissionResult, Long> {

    /** F-MS02 한 회원의 미션 기록, 최근 것부터. */
    List<MissionResult> findByMemberIdOrderByIdDesc(Long memberId);
}
