package com.example.kiostep.mission.dto;

import java.util.List;

/**
 * F-MS03 새로 만든 미션. 앱의 Mission + CafeMissionGoal과 맞춘다.
 *
 * @param situation    카페에 오게 된 사정 한 문장(이야기). 채점과는 상관없다
 * @param goal         해야 할 주문 한 문장. 정답에서 그대로 만든다
 * @param level        easy | normal | hard
 * @param timeLimitSec 제한 시간(초). 없으면 null
 * @param dining       DINE_IN | TAKE_OUT (골라야 하는 주문 방법)
 * @param aiWritten    상황 문장을 AI가 썼으면 true, 정해 둔 문장을 썼으면 false
 */
public record GeneratedMissionResponse(
        String id,
        String businessType,
        String title,
        String situation,
        String goal,
        String level,
        Integer timeLimitSec,
        List<String> hints,
        String dining,
        List<Line> lines,
        boolean aiWritten
) {
    /**
     * 담아야 할 메뉴 한 가지.
     *
     * @param temperature hot | iced. 온도를 고르지 않는 메뉴면 null
     * @param size        regular | large. 크기를 고르지 않는 메뉴(디저트)면 null
     * @param text        화면에 한 줄로 보여 줄 글(예: "차가운 카페라떼 큰 사이즈 2잔")
     */
    public record Line(
            String menuItemId,
            String menuName,
            int quantity,
            String temperature,
            String size,
            String text
    ) {}
}
