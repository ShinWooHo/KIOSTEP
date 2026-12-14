package com.example.kiostep.mission.dto;

import java.util.List;

/**
 * F-MS03 새로 만든 미션. 앱의 Mission + CafeMissionGoal / TrainMissionGoal과 맞춘다.
 *
 * @param brand        카페: 어느 카페에서 하는 미션인지(paik | mega | compose). 기차는 null
 * @param brandName    카페 이름(예: 메가MGC커피). 기차는 null
 * @param situation    오게 된 사정 한 문장(이야기). 채점과는 상관없다
 * @param goal         해야 할 일 한 문장. 정답에서 그대로 만든다
 * @param level        easy | normal | hard
 * @param timeLimitSec 제한 시간(초). 없으면 null
 * @param dining       카페: DINE_IN | TAKE_OUT (골라야 하는 주문 방법). 기차는 null
 * @param lines        카페: 담아야 할 메뉴. 기차는 빈 목록
 * @param aiWritten    상황 문장을 AI가 썼으면 true, 정해 둔 문장을 썼으면 false
 * @param credit       해내면 받는 크레딧. 오늘의 미션이 아니면 0
 * @param train        기차: 사야 할 표. 기차가 아니면 null
 * @param hospital     병원: 해야 할 업무. 병원이 아니면 null
 * @param extra        패스트푸드·영화관·공항: 정답 값과 한 줄 글. 그 밖에는 null
 * @param pay          카페: 결제 화면에서 골라야 하는 결제 수단(card | phone | coupon). 그 밖에는 null
 *                     (기차는 train.pay, 패스트푸드·영화관은 extra.spec의 pay에 들어 있다)
 */
public record GeneratedMissionResponse(
        String id,
        String businessType,
        String brand,
        String brandName,
        String title,
        String situation,
        String goal,
        String level,
        Integer timeLimitSec,
        List<String> hints,
        String dining,
        List<Line> lines,
        boolean aiWritten,
        int credit,
        Train train,
        Hospital hospital,
        Extra extra,
        String pay
) {
    /** 결제 수단을 따로 적지 않는 응답(카페가 아닌 업종). */
    public GeneratedMissionResponse(
            String id, String businessType, String brand, String brandName, String title,
            String situation, String goal, String level, Integer timeLimitSec, List<String> hints,
            String dining, List<Line> lines, boolean aiWritten, int credit, Train train,
            Hospital hospital, Extra extra) {
        this(id, businessType, brand, brandName, title, situation, goal, level, timeLimitSec,
                hints, dining, lines, aiWritten, credit, train, hospital, extra, null);
    }

    /** 패스트푸드·영화관·공항 미션이 아닌 응답(카페, 기차, 병원). */
    public GeneratedMissionResponse(
            String id, String businessType, String brand, String brandName, String title,
            String situation, String goal, String level, Integer timeLimitSec, List<String> hints,
            String dining, List<Line> lines, boolean aiWritten, int credit, Train train,
            Hospital hospital) {
        this(id, businessType, brand, brandName, title, situation, goal, level, timeLimitSec,
                hints, dining, lines, aiWritten, credit, train, hospital, null);
    }

    /**
     * 패스트푸드·영화관·공항 미션의 정답.
     *
     * @param spec  업종마다 다른 정답 값(예: 영화관은 movie, time, adults, teens, seniors)
     * @param texts 화면에 한 줄씩 보여 줄 글
     */
    public record Extra(java.util.Map<String, Object> spec, List<String> texts) {}

    /** 병원 미션이 아닌 응답(카페, 기차). */
    public GeneratedMissionResponse(
            String id, String businessType, String brand, String brandName, String title,
            String situation, String goal, String level, Integer timeLimitSec, List<String> hints,
            String dining, List<Line> lines, boolean aiWritten, int credit, Train train) {
        this(id, businessType, brand, brandName, title, situation, goal, level, timeLimitSec,
                hints, dining, lines, aiWritten, credit, train, null, null);
    }

    /**
     * 해야 할 병원 업무.
     *
     * @param service      reception(접수) | payment(수납) | certificate(서류 발급)
     * @param reserved     예약 확인으로 들어가야 하는지
     * @param departmentId 접수할 진료과(예: eye). 진료과를 고르지 않는 업무면 null
     * @param texts        화면에 한 줄씩 보여 줄 글(예: "진료 접수 누르기", "안과 고르기")
     */
    public record Hospital(
            String service,
            boolean reserved,
            String departmentId,
            List<String> texts
    ) {}

    /**
     * 담아야 할 메뉴 한 가지.
     *
     * @param temperature hot | iced. 온도를 고르지 않는 메뉴면 null
     * @param text        화면에 한 줄로 보여 줄 글(예: "차가운 카페라떼 2잔")
     */
    public record Line(
            String menuItemId,
            String menuName,
            int quantity,
            String temperature,
            String text
    ) {}

    /**
     * 사야 할 기차표. 출발역([departure])에서 도착역([arrival])까지.
     *
     * @param arrival          도착역 이름(예: 대전)
     * @param dayOffset        미션을 하는 날로부터 며칠 뒤 표인지. 1 내일, 2 모레
     * @param kind             fast(빠른 열차) | normal(보통 열차). 아무거나 괜찮으면 null
     * @param departBeforeHour 이 시각(시)보다 먼저 떠나는 열차여야 한다. 아무 때나 괜찮으면 null
     * @param texts            화면에 한 줄씩 보여 줄 글(예: "부산에서 대전 가는 표", "내일 출발", "경로 2명")
     * @param departure        출발역 이름. 앱은 이 역을 '지금 계신 곳'으로 보여 준다
     * @param departTime       타야 하는 열차가 떠나는 시각("09:12"). 시각을 정하지 않았으면 null
     * @param departFromHour   이 시각(시)이나 그 뒤에 떠나는 열차여야 한다(12면 낮 12시 정각부터). 아무 때나 괜찮으면 null
     * @param pay              써야 하는 결제 수단(card | phone | coupon)
     */
    public record Train(
            String arrival,
            int dayOffset,
            int adults,
            int children,
            int seniors,
            String kind,
            Integer departBeforeHour,
            List<String> texts,
            String departure,
            String departTime,
            Integer departFromHour,
            String pay
    ) {}
}