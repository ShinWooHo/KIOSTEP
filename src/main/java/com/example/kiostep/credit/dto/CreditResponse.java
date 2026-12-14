package com.example.kiostep.credit.dto;

import com.example.kiostep.credit.domain.CreditEntry;
import java.time.LocalDateTime;
import java.util.List;

/**
 * F-CR01 내 크레딧.
 *
 * @param balance 지금 가진 크레딧
 * @param entries 받고 쓴 기록, 최근 것부터
 */
public record CreditResponse(int balance, List<Entry> entries) {

    /**
     * @param amount      받았으면 양수, 썼으면 음수
     * @param type        MISSION | EXCHANGE
     * @param voucherCode 교환권 번호(교환 기록에만 있다. 시연용 가짜 번호)
     */
    public record Entry(
            Long id, int amount, String type, String description, String voucherCode,
            LocalDateTime createdAt) {

        public static Entry from(CreditEntry e) {
            return new Entry(e.getId(), e.getAmount(), e.getType().name(), e.getDescription(),
                    e.getVoucherCode(), e.getCreatedAt());
        }
    }
}
