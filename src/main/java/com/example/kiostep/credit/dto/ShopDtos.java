package com.example.kiostep.credit.dto;

import com.example.kiostep.credit.domain.ShopProduct;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

/** F-CR03 크레딧샵 요청·응답 묶음. */
public final class ShopDtos {

    private ShopDtos() {}

    /** 바꿀 수 있는 교환권 한 가지. cost는 필요한 크레딧. */
    public record Product(String id, String brand, String name, int cost, String emoji) {
        public static Product from(ShopProduct p) {
            return new Product(p.id(), p.brand(), p.label(), p.cost(), p.emoji());
        }
    }

    public record ExchangeRequest(@NotNull Long memberId, @NotBlank String productId) {}

    /**
     * 교환 결과.
     *
     * @param voucherCode 교환권 번호(시연용 가짜 번호)
     * @param balance     바꾼 뒤 남은 크레딧
     */
    public record ExchangeResponse(String productName, int cost, String voucherCode, int balance) {}
}
