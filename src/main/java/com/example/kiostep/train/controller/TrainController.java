package com.example.kiostep.train.controller;

import com.example.kiostep.train.dto.StationResponse;
import com.example.kiostep.train.dto.TrainResponse;
import com.example.kiostep.train.service.TrainService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.util.List;

@Tag(name = "Train", description = "기차 예매 키오스크(역·시간표")
@RestController
@RequestMapping("/api/train")
@RequiredArgsConstructor
public class TrainController {

    private final TrainService trainService;

    @Operation(summary = "주요역 목록")
    @GetMapping("/stations")
    public List<StationResponse> stations() {
        return trainService.getStations();
    }

    @Operation(summary = "구간·날짜별 열차 목록")
    @GetMapping("/schedules")
    public List<TrainResponse> schedules(
        @RequestParam String dep,
        @RequestParam String arr,
        @RequestParam @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
    LocalDate date) {
    return trainService.getSchedules(dep, arr, date);
    }
}
