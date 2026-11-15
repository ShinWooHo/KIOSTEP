package com.example.kiostep.train.domain;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * 열차 시간표 (TAGO GetStrtpntAlocFndTrainInfo). 날짜·구간별로 저장한다.
 */
@Entity
@Table(name = "train_schedule")
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TrainSchedule {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id")
    private Long id;

    /**
     * 운행 날짜 (요청한 depPlandTime의 날짜)
     */
    @Column(name = "run_date", nullable = false)
    private LocalDate runDate;

    /**
     * trainno: "00001" (앞자리 0 유지를 위해 문자열)
     */
    @Column(name = "train_no", nullable = false, length = 10)
    private String trainNo;

    /**
     * traingradename: KTX, 무궁화호 ...
     */
    @Column(name = "train_grade", nullable = false, length = 30)
    private String trainGrade;

    /**
     * 요청에 사용한 depPlaceId
     */
    @Column(name = "depart_station_id", nullable = false, length = 20)
    private String departStationId;

    /**
     * 요청에 사용한 arrPlaceId
     */
    @Column(name = "arrive_station_id", nullable = false, length = 20)
    private String arriveStationId;

    /**
     * depplandtime: 20261116051300
     */
    @Column(name = "depart_at", nullable = false)
    private LocalDateTime departAt;

    /**
     * arrplandtime (다음 날일 수 있음)
     */
    @Column(name = "arrive_at", nullable = false)
    private LocalDateTime arriveAt;

    /**
     * adultcharge: 어른 1명 요금
     */
    @Column(name = "adult_price", nullable = false)
    private int adultPrice;

    /**
     * 남은 좌석 (API에 없음, 임의 값) 0이면 매진
     */
    @Column(name = "seats_left", nullable = false)
    private int seatsLeft;

    public boolean isSoldOut() {
        return seatsLeft == 0;
    }
}
