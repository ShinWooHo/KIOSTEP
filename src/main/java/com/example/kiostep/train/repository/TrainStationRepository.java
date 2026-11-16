package com.example.kiostep.train.repository;

import com.example.kiostep.train.domain.TrainStation;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface TrainStationRepository extends JpaRepository<TrainStation, String> {

    /**
     * 주요역만, 표시 순서대로
     */
    List<TrainStation> findAllByMajorTrueOrderBySortOrderAsc();
}
