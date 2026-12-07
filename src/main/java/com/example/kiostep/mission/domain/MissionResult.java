package com.example.kiostep.mission.domain;

import com.example.kiostep.cafe.domain.CafeOrder;
import com.example.kiostep.member.domain.Member;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import java.time.LocalDateTime;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * F-MS01 미션 수행 기록. 채점은 앱이 하고, 서버는 결과를 저장한다.
 */
@Entity
@Table(name = "mission_result")
@Getter
@NoArgsConstructor
public class MissionResult {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** 미션을 한 회원. 로그인 없이 했으면 null. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id")
    private Member member;

    /** 앱의 미션 번호(예: cafe1). */
    @Column(nullable = false, length = 30)
    private String missionId;

    /** 업종(cafe / train / hospital / fastfood / cinema / airport). */
    @Column(nullable = false, length = 20)
    private String businessType;

    /** 미션 제목. 예전 기록이거나 앱이 보내지 않았으면 null. */
    @Column(length = 100)
    private String missionTitle;

    /** 미션 목표 문장(연습 중 화면 위에 보이던 글). 예전 기록이면 null. */
    @Column(length = 300)
    private String missionGoal;

    /** 미션을 한 가게(예: 메가MGC커피, 버거킹). 가게가 따로 없는 업종이면 null. */
    @Column(length = 30)
    private String placeName;

    private boolean success;

    /** 미션 시작부터 끝낼 때까지 걸린 시간(초). */
    private int elapsedSec;

    /** 실패한 이유. 성공이면 null. */
    @Column(length = 500)
    private String failReason;

    /** 이 미션에서 만든 카페 주문. 카페 미션이 아니거나 주문 저장에 실패했으면 null. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "cafe_order_id")
    private CafeOrder cafeOrder;

    @Column(length = 10)
    private String inputMode;

    private LocalDateTime createdAt;

    public MissionResult(Member member, String missionId, String businessType,
                         boolean success, int elapsedSec, String failReason,
                         CafeOrder cafeOrder, String inputMode,
                         String missionTitle, String missionGoal, String placeName) {
        this.member = member;
        this.missionId = missionId;
        this.businessType = businessType;
        this.success = success;
        this.elapsedSec = elapsedSec;
        this.failReason = failReason;
        this.cafeOrder = cafeOrder;
        this.inputMode = inputMode;
        this.missionTitle = missionTitle;
        this.missionGoal = missionGoal;
        this.placeName = placeName;
        this.createdAt = LocalDateTime.now();
    }
}