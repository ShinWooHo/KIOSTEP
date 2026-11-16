package com.example.kiostep.train.dto;

import com.example.kiostep.train.domain.TrainSchedule;

import java.time.format.DateTimeFormatter;

public record TrainResponse(
        String id,
        String type,
        String number,
        String departTime,
        String arriveTime,
        boolean arrivesNextDay,
        int adultPrice,
        int seatsLeft,
        boolean soldOut
) {

    private static final DateTimeFormatter HH_MM = DateTimeFormatter.ofPattern("HH:mm");

    public static TrainResponse from(TrainSchedule t) {
        return new TrainResponse(
                String.valueOf(t.getId()),
                t.getTrainGrade(),
                t.getTrainNo(),
                t.getDepartAt().format(HH_MM),
                t.getArriveAt().format(HH_MM),
                t.getArriveAt().toLocalDate().isAfter(t.getDepartAt().toLocalDate()),
                t.getAdultPrice(),
                t.getSeatsLeft(),
                t.isSoldOut());
    }
}
