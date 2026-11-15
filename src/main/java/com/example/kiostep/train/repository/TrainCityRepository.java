package com.example.kiostep.train.repository;

import com.example.kiostep.train.domain.TrainCity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TrainCityRepository extends JpaRepository<TrainCity, String> {
}
