package com.example.kiostep.train.repository;

import com.example.kiostep.train.domain.TrainReservation;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface TrainReservationRepository extends JpaRepository<TrainReservation, Long> {

    /**
     * 내 예매 내역, 최신순
     */
    List<TrainReservation> findAllByMemberIdOrderByCreatedAtDesc(Long memberId);
}
