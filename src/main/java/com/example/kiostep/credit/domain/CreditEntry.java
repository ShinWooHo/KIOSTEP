package com.example.kiostep.credit.domain;

import com.example.kiostep.member.domain.Member;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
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
 * F-CR01 크레딧이 들어오고 나간 기록 한 줄. 회원이 가진 크레딧은 이 기록의 합이다.
 * 미션으로 받으면 +, 크레딧샵에서 바꾸면 -.
 */
@Entity
@Table(name = "credit_entry")
@Getter
@NoArgsConstructor
public class CreditEntry {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "member_id", nullable = false)
    private Member member;

    /** 받은 크레딧은 양수, 쓴 크레딧은 음수. */
    private int amount;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private CreditType type;

    /** 화면에 보여 줄 설명(예: "오늘의 미션", "GS25 모바일 상품권 1,000원"). */
    @Column(nullable = false, length = 100)
    private String description;

    /** 교환권 번호. 교환 기록에만 있다. 시연용으로 만든 가짜 번호다. */
    @Column(length = 30)
    private String voucherCode;

    private LocalDateTime createdAt;

    public CreditEntry(Member member, int amount, CreditType type, String description,
                       String voucherCode) {
        this.member = member;
        this.amount = amount;
        this.type = type;
        this.description = description;
        this.voucherCode = voucherCode;
        this.createdAt = LocalDateTime.now();
    }
}
