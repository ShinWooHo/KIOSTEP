package com.example.kiostep.train.dto;

import com.example.kiostep.train.domain.TrainStation;

public record StationResponse(String id, String name, boolean isMajor) {

    public static StationResponse from(TrainStation s) {
        return new StationResponse(s.getId(), s.getName(), s.isMajor());
    }
}
