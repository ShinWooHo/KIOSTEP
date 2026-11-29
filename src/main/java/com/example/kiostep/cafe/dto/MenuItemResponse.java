package com.example.kiostep.cafe.dto;

import com.example.kiostep.cafe.domain.MenuItem;

/**
 * F-C02 메뉴 응답. 앱 MenuItem 필드명과 동일(isPopular 포함).
 *
 * @param price     기본 값(온도를 고르는 메뉴는 따뜻한 것의 값)
 * @param icedExtra 차갑게 고르면 더 붙는 값
 * @param food      먹을거리인지("개"로 센다)
 */
public record MenuItemResponse(
        String id,
        String brandId,
        String categoryId,
        String name,
        int price,
        int icedExtra,
        String emoji,
        String art,
        boolean hasTemperature,
        boolean food,
        boolean isPopular,
        boolean soldOut
) {
    public static MenuItemResponse from(MenuItem m) {
        return new MenuItemResponse(
                m.getId(), m.getBrandId(), m.getCategoryId(), m.getName(), m.getPrice(),
                m.getIcedExtra(), m.getEmoji(), m.getArt(), m.isHasTemperature(), m.isFood(),
                m.isPopular(), m.isSoldOut());
    }
}
