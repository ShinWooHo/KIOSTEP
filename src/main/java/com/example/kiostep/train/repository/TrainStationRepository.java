package com.example.kiostep.train.repository;

import com.example.kiostep.train.domain.TrainStation;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface TrainStationRepository extends JpaRepository<TrainStation, String> {

    /**
     * 주요역만, 표시 순서대로
     */
    List<TrainStation> findAllByMajorTrueOrderBySortOrderAsc();

    /**
     * 이름으로 주요역 찾기(기차 미션이 실제 시간표에서 열차를 고를 때 쓴다)
     */
    Optional<TrainStation> findFirstByNameAndMajorTrue(String name);
}
