package com.example.kiostep.cafe.dto;

import com.example.kiostep.cafe.domain.MenuItem;

/**
 * F-C02 메뉴 응답. 앱 MenuItem 필드명과 동일(isPopular 포함).
 */
public record MenuItemResponse(
        String id,
        String categoryId,
        String name,
        int price,
        String emoji,
        boolean hasTemperature,
        boolean isPopular,
        boolean soldOut
) {
    public static MenuItemResponse from(MenuItem m) {
        return new MenuItemResponse(
                m.getId(), m.getCategoryId(), m.getName(), m.getPrice(),
                m.getEmoji(), m.isHasTemperature(), m.isPopular(), m.isSoldOut());
    }
}
