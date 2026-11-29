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
 * @param train        기차: 사야 할 표. 카페는 null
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
        Train train
) {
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
     * 사야 할 기차표. 출발역은 연습에서 늘 서울이다.
     *
     * @param arrival          도착역 이름(예: 대전)
     * @param dayOffset        미션을 하는 날로부터 며칠 뒤 표인지. 1 내일, 2 모레
     * @param kind             fast(빠른 열차) | normal(보통 열차). 아무거나 괜찮으면 null
     * @param departBeforeHour 이 시각(시)보다 먼저 떠나는 열차여야 한다. 아무 때나 괜찮으면 null
     * @param texts            화면에 한 줄씩 보여 줄 글(예: "대전 가는 표", "내일 출발", "경로 2명")
     */
    public record Train(
            String arrival,
            int dayOffset,
            int adults,
            int children,
            int seniors,
            String kind,
            Integer departBeforeHour,
            List<String> texts
    ) {}
}