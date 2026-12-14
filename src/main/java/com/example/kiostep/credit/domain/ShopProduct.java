package com.example.kiostep.credit.domain;

import java.util.Arrays;
import java.util.Optional;

/**
 * F-CR03 크레딧샵에서 바꿀 수 있는 교환권. 1크레딧을 1원으로 본다.
 * 시연용이라 실제 교환권은 발급하지 않는다(발급 대행사와 계약이 있어야 한다).
 */
public enum ShopProduct {
    NAVERPAY_1000("naverpay-1000", "네이버페이", "네이버페이 포인트 1,000원", 1000, "💚"),
    NAVERPAY_5000("naverpay-5000", "네이버페이", "네이버페이 포인트 5,000원", 5000, "💚"),
    GS25_1000("gs25-1000", "GS25", "GS25 모바일 상품권 1,000원", 1000, "🏪"),
    GS25_3000("gs25-3000", "GS25", "GS25 모바일 상품권 3,000원", 3000, "🏪"),
    GS25_5000("gs25-5000", "GS25", "GS25 모바일 상품권 5,000원", 5000, "🏪");

    private final String id;
    private final String brand;
    private final String label;
    private final int cost;
    private final String emoji;

    ShopProduct(String id, String brand, String label, int cost, String emoji) {
        this.id = id;
        this.brand = brand;
        this.label = label;
        this.cost = cost;
        this.emoji = emoji;
    }

    public String id() {
        return id;
    }

    public String brand() {
        return brand;
    }

    public String label() {
        return label;
    }

    public int cost() {
        return cost;
    }

    public String emoji() {
        return emoji;
    }

    public static Optional<ShopProduct> find(String id) {
        return Arrays.stream(values()).filter(p -> p.id.equals(id)).findFirst();
    }
}
