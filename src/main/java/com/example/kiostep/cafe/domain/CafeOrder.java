package com.example.kiostep.cafe.domain;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import com.example.kiostep.member.domain.Member;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * F-C03 카페 모의 주문(가상 결제). 실제 결제망과 연결하지 않는다.
 */
@Entity
@Table(name = "cafe_order")
@Getter
@NoArgsConstructor
public class CafeOrder {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Enumerated(EnumType.STRING)
    private DiningOption dining;

    private int totalPrice;

    private LocalDateTime createdAt;

    @OneToMany(mappedBy = "order", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<OrderLine> lines = new ArrayList<>();

    /** 주문한 회원. 로그인 없이 둘러보며 주문했으면 null. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id")
    private Member member;

    public CafeOrder(DiningOption dining, Member member) {
        this.dining = dining;
        this.member = member;
        this.createdAt = LocalDateTime.now();
    }

    /** 주문 항목을 추가하면서 합계를 다시 계산한다. */
    public void addLine(OrderLine line) {
        line.assignOrder(this);
        lines.add(line);
        this.totalPrice += line.getLineTotal();
    }
}
