package com.example.kiostep.train.service;

import com.example.kiostep.train.dto.StationResponse;
import com.example.kiostep.train.dto.TrainResponse;
import com.example.kiostep.train.repository.TrainScheduleRepository;
import com.example.kiostep.train.repository.TrainStationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.example.kiostep.train.domain.TrainSchedule;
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

    /**
     * 구간·날짜별 열차 목록.
     * 그날 시간표를 가져오지 않았으면(공공데이터는 며칠치만 받는다)
     * 저장해 둔 가장 최근 날의 시간표를 대신 보여 준다.
     * 열차 시간표는 날마다 거의 같아서 연습용으로는 충분하다.
     */
    @Transactional(readOnly = true)
    public List<TrainResponse> getSchedules(String dep, String arr, LocalDate date) {
        if (dep.equals(arr)) {
            throw new IllegalArgumentException("출발역과 도착역이 같습니다.");
        }

        List<TrainSchedule> schedules = findByRunDate(dep, arr, date);
        if (schedules.isEmpty()) {
            schedules = trainScheduleRepository
                    .findFirstByDepartStationIdAndArriveStationIdOrderByRunDateDesc(dep, arr)
                    .map(latest -> findByRunDate(dep, arr, latest.getRunDate()))
                    .orElse(List.of());
        }

        return schedules.stream()
                .filter(s -> s.getAdultPrice() > 0)
                .map(TrainResponse::from)
                .toList();
    }

    private List<TrainSchedule> findByRunDate(String dep, String arr, LocalDate date) {
        return trainScheduleRepository
                .findAllByDepartStationIdAndArriveStationIdAndRunDateOrderByDepartAtAsc(dep, arr, date);
    }
}
