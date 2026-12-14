package com.example.kiostep.mission.controller;

import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import com.example.kiostep.mission.dto.MissionResultRequest;
import com.example.kiostep.mission.dto.MissionResultResponse;
import com.example.kiostep.mission.dto.MissionStatsResponse;
import com.example.kiostep.mission.service.ExtraMissionGenerator;
import com.example.kiostep.mission.service.HospitalMissionGenerator;
import com.example.kiostep.mission.service.MissionGenerator;
import com.example.kiostep.mission.service.MissionService;
import com.example.kiostep.mission.service.MissionStatsService;
import com.example.kiostep.mission.service.TrainMissionGenerator;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 미션 API. */
@Tag(name = "Mission", description = "미션 만들기와 결과 기록")
@RestController
@RequestMapping("/api/missions")
@RequiredArgsConstructor
public class MissionController {

    private final MissionService missionService;
    private final MissionGenerator missionGenerator;
    private final MissionStatsService missionStatsService;
    private final TrainMissionGenerator trainMissionGenerator;
    private final HospitalMissionGenerator hospitalMissionGenerator;
    private final ExtraMissionGenerator extraMissionGenerator;

    /**
     * F-MS03 새 미션 만들기. 부를 때마다 다른 미션이 나온다. 카페, 기차, 병원이 된다.
     * 카페: brand(paik | mega | compose)를 주지 않으면 세 카페 중 하나를 고른다.
     * daily=true이고 memberId가 있으면 그 회원의 오늘의 미션이 되어, 해내면 크레딧을 준다(F-CR02).
     * 크레딧은 카페, 기차, 병원 미션 모두에 걸리고, 셋을 합쳐 하루에 한 번만 받는다.
     */
    @Operation(summary = "새 미션 만들기(카페 / 기차 / 병원)")
    @PostMapping("/generate")
    public GeneratedMissionResponse generate(
            @RequestParam(defaultValue = "cafe") String businessType,
            @RequestParam(required = false) String brand,
            @RequestParam(required = false) Long memberId,
            @RequestParam(defaultValue = "false") boolean daily) {
        return switch (businessType) {
            case "cafe" -> missionGenerator.generateCafe(brand, memberId, daily);
            case "train" -> trainMissionGenerator.generateTrain(memberId, daily);
            case "hospital" -> hospitalMissionGenerator.generateHospital(memberId, daily);
            case "fastfood" -> extraMissionGenerator.generateFastfood(memberId, daily);
            case "cinema" -> extraMissionGenerator.generateCinema(memberId, daily);
            case "airport" -> extraMissionGenerator.generateAirport(memberId, daily);
            default -> throw new IllegalArgumentException("없는 업종입니다: " + businessType);
        };
    }

    /** F-MS01 미션 결과 저장 */
    @Operation(summary = "미션 결과 저장")
    @PostMapping("/results")
    @ResponseStatus(HttpStatus.CREATED)
    public MissionResultResponse saveResult(@Valid @RequestBody MissionResultRequest request) {
        return missionService.saveResult(request);
    }

    /** F-MS02 회원별 미션 기록 조회(최근 것부터) */
    @Operation(summary = "회원별 미션 기록 조회")
    @GetMapping("/results")
    public List<MissionResultResponse> getResults(@RequestParam Long memberId) {
        return missionService.getResults(memberId);
    }


    /** F-MS04 회원별 미션 통계. businessType(cafe / train / hospital)을 안 주면 모두 합친다. */
    @Operation(summary = "회원별 미션 통계")
    @GetMapping("/stats")
    public MissionStatsResponse getStats(@RequestParam Long memberId,
                                         @RequestParam(required = false) String businessType) {
        return missionStatsService.getStats(memberId, businessType);
    }
}