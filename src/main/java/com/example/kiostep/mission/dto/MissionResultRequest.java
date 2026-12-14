package com.example.kiostep.mission.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.*;

import java.time.LocalDate;
import java.util.List;

/**
 * F-MS01 미션 결과 저장 요청.
 * memberId: 로그인한 회원 번호(없으면 null)
 * cafeOrderId: 이 미션에서 만든 카페 주문 번호(없으면 null)
 * train: 이 미션에서 산 기차표(기차 미션이 아니면 null)
 * hospital: 병원 미션에서 한 일(병원 미션이 아니면 null)
 * answer: 패스트푸드·영화관·공항 미션에서 한 일을 "값|값|값"으로 적은 글(그 밖에는 null)
 * missionTitle, missionGoal, placeName: 기록 화면에 보여 줄 미션 제목, 목표 문장, 가게 이름(없으면 null)
 * pay: 카페 미션에서 고른 결제 수단(card | phone | coupon). 보내지 않는 예전 앱이나 다른 업종은 null
 */
public record MissionResultRequest(
        Long memberId,
        @NotBlank @Size(max = 30) String missionId,
        @NotBlank @Size(max = 20) String businessType,
        @NotNull Boolean success,
        @Min(0) int elapsedSec,
        @Size(max = 500) String failReason,
        Long cafeOrderId,
        @Pattern(regexp = "VOICE|TOUCH") String inputMode,
        @Valid @Size(max = 30) List<Step> steps,
        @Valid TrainTicket train,
        @Valid HospitalVisit hospital,
        @Size(max = 300) String answer,
        @Size(max = 100) String missionTitle,
        @Size(max = 300) String missionGoal,
        @Size(max = 30) String placeName,
        @Pattern(regexp = "card|phone|coupon") String pay
) {

    /** 결제 수단 없이 저장할 때(예전 앱, 카페가 아닌 업종). */
    public MissionResultRequest(Long memberId, String missionId, String businessType,
                                Boolean success, int elapsedSec, String failReason,
                                Long cafeOrderId, String inputMode, List<Step> steps,
                                TrainTicket train, HospitalVisit hospital, String answer,
                                String missionTitle, String missionGoal, String placeName) {
        this(memberId, missionId, businessType, success, elapsedSec, failReason,
                cafeOrderId, inputMode, steps, train, hospital, answer,
                missionTitle, missionGoal, placeName, null);
    }

    /** 미션 제목·목표·가게 없이 저장할 때(예전 앱, 테스트). */
    public MissionResultRequest(Long memberId, String missionId, String businessType,
                                Boolean success, int elapsedSec, String failReason,
                                Long cafeOrderId, String inputMode, List<Step> steps,
                                TrainTicket train, HospitalVisit hospital, String answer) {
        this(memberId, missionId, businessType, success, elapsedSec, failReason,
                cafeOrderId, inputMode, steps, train, hospital, answer, null, null, null);
    }

    /** 패스트푸드·영화관·공항이 아닌 결과(카페, 기차, 병원). */
    public MissionResultRequest(Long memberId, String missionId, String businessType,
                                Boolean success, int elapsedSec, String failReason,
                                Long cafeOrderId, String inputMode, List<Step> steps,
                                TrainTicket train, HospitalVisit hospital) {
        this(memberId, missionId, businessType, success, elapsedSec, failReason,
                cafeOrderId, inputMode, steps, train, hospital, null);
    }

    /** 병원 방문 없이 저장할 때(카페, 기차 미션). */
    public MissionResultRequest(Long memberId, String missionId, String businessType,
                                Boolean success, int elapsedSec, String failReason,
                                Long cafeOrderId, String inputMode, List<Step> steps,
                                TrainTicket train) {
        this(memberId, missionId, businessType, success, elapsedSec, failReason,
                cafeOrderId, inputMode, steps, train, null, null);
    }

    /**
     * 병원 미션에서 한 일. 병원도 서버에 접수가 남지 않아, 앱이 한 일을 함께 보낸다.
     * 서버는 이것을 미션의 정답, 회원의 출생연도와 다시 맞춰 보고 크레딧을 준다(F-CR02).
     * 본인 확인에서 누른 생년월일은 맞춰 보기만 하고 저장하지 않는다.
     *
     * @param service      reception(접수) | payment(수납) | certificate(서류 발급)
     * @param reserved     예약 확인으로 들어갔는지
     * @param departmentId 접수한 진료과. 고르지 않았으면 null
     * @param birthYy      본인 확인에서 누른 생년월일의 앞 두 자리(예: 1955년생이면 55)
     * @param birth        본인 확인에서 누른 생년월일 6자리(예: 550312). 예전 앱은 보내지 않는다.
     *                     회원이 생년월일을 적고 가입했으면 이 값이 그 생년월일과 같아야 한다.
     */
    public record HospitalVisit(
            @NotBlank @Pattern(regexp = "reception|payment|certificate") String service,
            boolean reserved,
            @Size(max = 20) String departmentId,
            @Min(0) @Max(99) int birthYy,
            @Pattern(regexp = "\\d{6}") String birth
    ) {
        /** 생년월일 앞 두 자리만 보내던 예전 모양. */
        public HospitalVisit(String service, boolean reserved, String departmentId, int birthYy) {
            this(service, reserved, departmentId, birthYy, null);
        }
    }

    /** 단계 기록 없이 저장할 때(예전 앱, 테스트). */
    public MissionResultRequest(Long memberId, String missionId, String businessType,
                                Boolean success, int elapsedSec, String failReason,
                                Long cafeOrderId) {
        this(memberId, missionId, businessType, success, elapsedSec, failReason,
                cafeOrderId, null, null, null);
    }

    /** 산 기차표 없이 저장할 때(카페 미션). */
    public MissionResultRequest(Long memberId, String missionId, String businessType,
                                Boolean success, int elapsedSec, String failReason,
                                Long cafeOrderId, String inputMode, List<Step> steps) {
        this(memberId, missionId, businessType, success, elapsedSec, failReason,
                cafeOrderId, inputMode, steps, null);
    }

    /**
     * 기차 미션에서 산 표. 기차는 서버에 주문이 남지 않아, 앱이 산 표를 함께 보낸다.
     * 서버는 이 표를 미션의 정답과 다시 맞춰 보고 크레딧을 준다(F-CR02).
     *
     * @param arrival    도착역 이름(예: 대전)
     * @param date       타는 날
     * @param kind       fast(빠른 열차) | normal(보통 열차). 고르지 않았으면 null
     * @param departHour 고른 열차가 떠나는 시(0~23)
     * @param departure  출발역 이름(지금 계신 곳). 예전 앱은 보내지 않는다(null이면 서울)
     * @param departTime 고른 열차가 떠나는 시각("09:12"). 예전 앱은 보내지 않는다(null이면 시만 본다)
     * @param pay        고른 결제 수단(card | phone | coupon). 예전 앱은 보내지 않는다(null이면 보지 않는다)
     */
    public record TrainTicket(
            @NotBlank @Size(max = 20) String arrival,
            @NotNull LocalDate date,
            @Min(0) int adults,
            @Min(0) int children,
            @Min(0) int seniors,
            @Pattern(regexp = "fast|normal") String kind,
            @Min(0) @Max(23) int departHour,
            @Size(max = 20) String departure,
            @Pattern(regexp = "\\d{2}:\\d{2}") String departTime,
            @Pattern(regexp = "card|phone|coupon") String pay
    ) {
        /** 결제 수단을 보내지 않는 표(예전 앱, 테스트). */
        public TrainTicket(String arrival, LocalDate date, int adults, int children, int seniors,
                           String kind, int departHour, String departure, String departTime) {
            this(arrival, date, adults, children, seniors, kind, departHour, departure, departTime, null);
        }
    }

    /** 한 단계의 기록. */
    public record Step(
            @NotBlank @Size(max = 20) String name,
            @Min(0) int durationMs,
            @Min(0) int mistakeCount,
            @Min(0) int touchCount,
            @Min(0) int voiceTry,
            @Min(0) int voiceOk
    ) {}
}