package com.example.kiostep.cafe.dto;

import com.example.kiostep.cafe.domain.MenuCategory;

/** F-C01 분류 응답. 앱 MenuCategory와 동일. */
public record CategoryResponse(String id, String brandId, String name) {
    public static CategoryResponse from(MenuCategory c) {
        return new CategoryResponse(c.getId(), c.getBrandId(), c.getName());
    }
}
