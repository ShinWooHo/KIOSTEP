package com.example.kiostep.train.domain;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import java.time.LocalDateTime;

/**
 * 기차표 모의 예매 (실제 결제 없음). 예매 시점의 정보를 복사해 둔다.
 */
@Entity
@Table(name = "train_reservation")
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class TrainReservation {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /**
     * 로그인 회원 id. 둘러보기(비로그인)면 null
     */
    private Long memberId;

    private Long scheduleId;

    private String trainNo;
    private String trainGrade;

    private String departStationName;
    private String arriveStationName;

    private LocalDateTime departAt;
    private LocalDateTime arriveAt;

    private int adults;
    private int children;
    /**
     * 경로(만 65세 이상)
     */
    private int seniors;

    private int totalPrice;

    private LocalDateTime createdAt;

    public int getTotalPeople() {
        return adults + children + seniors;
    }
}
