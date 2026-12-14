package com.example.kiostep.cafe.dto;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.List;

/**
 * F-C03 주문 생성 요청.
 * dining: "DINE_IN" | "TAKE_OUT"
 * size:   "regular" | "large"   temperature: "hot" | "iced" | null
 * memberId: 로그인한 회원 번호. 로그인 없이 주문하면 null.
 */
public record OrderRequest(
        @NotNull String dining,
        @NotEmpty List<Line> lines,
        Long memberId
) {
    public record Line(
            @NotNull String menuItemId,
            String temperature,
            String size,
            int quantity
    ) {}
}
