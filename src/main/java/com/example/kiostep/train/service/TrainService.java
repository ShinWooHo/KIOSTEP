package com.example.kiostep.train.service;

import com.example.kiostep.train.dto.StationResponse;
import com.example.kiostep.train.dto.TrainResponse;
import com.example.kiostep.train.repository.TrainScheduleRepository;
import com.example.kiostep.train.repository.TrainStationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;

@Service
@RequiredArgsConstructor
public class TrainService {

    private final TrainStationRepository trainStationRepository;
    private final TrainScheduleRepository trainScheduleRepository;

    @Transactional(readOnly = true)
    public List<StationResponse> getStations() {
        return trainStationRepository.findAllByMajorTrueOrderBySortOrderAsc()
                .stream().map(StationResponse::from).toList();
    }

    @Transactional(readOnly = true)
    public List<TrainResponse> getSchedules(String dep, String arr, LocalDate date) {
        if (dep.equals(arr)) {
            throw new IllegalArgumentException("출발역과 도착역이 같습니다.");
        }

        return trainScheduleRepository.findAllByDepartStationIdAndArriveStationIdAndRunDateOrderByDepartAtAsc(dep, arr, date)
                .stream()
                .filter(s -> s.getAdultPrice() > 0)
                .map(TrainResponse::from)
                .toList();
    }
}
