package com.example.kiostep.train.repository;

import com.example.kiostep.train.domain.TrainSchedule;
import org.springframework.data.jpa.repository.JpaRepository;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface TrainScheduleRepository extends JpaRepository<TrainSchedule, Long> {

    /**
     * 가져오기할 때 중복 저장 방지
     */
    boolean existsByRunDateAndTrainNoAndDepartStationIdAndArriveStationId(
            LocalDate runDate, String trainNo, String departStationId, String arriveStationId
    );

    /**
     * 앱의 열차 목록 화면용: 구간·날짜로 조회, 출발 시각 순
     */
    List<TrainSchedule> findAllByDepartStationIdAndArriveStationIdAndRunDateOrderByDepartAtAsc(
            String departStationId, String arriveStationId, LocalDate runDate
    );


    /**
     * 이 구간을 저장해 둔 날 중 가장 늦은 날의 한 건.
     * 그날 시간표가 없을 때 대신 쓸 날을 찾는다.
     */
    Optional<TrainSchedule> findFirstByDepartStationIdAndArriveStationIdOrderByRunDateDesc(
            String departStationId, String arriveStationId
    );
}
