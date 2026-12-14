package com.example.kiostep.mission.domain;

import jakarta.persistence.*;
import lombok.Generated;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "mission_step_log")
@Getter
@NoArgsConstructor
public class MissionStepLog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** 어느 미션 기록의 단계인지. */
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "mission_result_id", nullable = false)
    private MissionResult missionResult;

    /** 몇 번째 단계인지(1부터). */
    private int stepOrder;

    /** 단계 이름(예: 메뉴, 결제, 도착역). */
    @Column(nullable = false, length = 20)
    private String stepName;

    /** 이 단계에 머문 시간(밀리초). */
    private int durationMs;

    /** 실수 횟수(뒤로 가기, 음성 인식 실패, 채점에서 틀린 항목). */
    private int mistakeCount;

    /** 화면을 누른 횟수. */
    private int touchCount;

    /** 말로 해 본 횟수. */
    private int voiceTry;

    /** 그중 알아들은 횟수. */
    private int voiceOk;

    public MissionStepLog(MissionResult missionResult, int stepOrder, String stepName,
                          int durationMs, int mistakeCount, int touchCount,
                          int voiceTry, int voiceOk) {
        this.missionResult = missionResult;
        this.stepOrder = stepOrder;
        this.stepName = stepName;
        this.durationMs = durationMs;
        this.mistakeCount = mistakeCount;
        this.touchCount = touchCount;
        this.voiceTry = voiceTry;
        this.voiceOk = voiceOk;
    }
}
