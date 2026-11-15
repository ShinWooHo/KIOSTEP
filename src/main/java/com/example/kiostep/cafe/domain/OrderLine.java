package com.example.kiostep.cafe.domain;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * F-C03 주문 항목 한 줄. 주문 시점의 메뉴명·단가를 스냅샷으로 보관한다.
 */
@Entity
@Table(name = "cafe_order_line")
@Getter
@NoArgsConstructor
public class OrderLine {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne
    @JoinColumn(name = "order_id")
    private CafeOrder order;

    private String menuItemId;
    private String menuName;

    /** 따뜻하게/차갑게. 선택 없으면 null */
    private String temperature;

    /** 보통/크게 */
    private String size;

    private int quantity;

    /** 옵션(사이즈 추가금) 반영한 1잔 가격 */
    private int unitPrice;

    public OrderLine(String menuItemId, String menuName, String temperature,
                     String size, int quantity, int unitPrice) {
        this.menuItemId = menuItemId;
        this.menuName = menuName;
        this.temperature = temperature;
        this.size = size;
        this.quantity = quantity;
        this.unitPrice = unitPrice;
    }

    void assignOrder(CafeOrder order) {
        this.order = order;
    }

    public int getLineTotal() {
        return unitPrice * quantity;
    }
}
