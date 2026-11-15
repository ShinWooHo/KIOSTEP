package com.example.kiostep.cafe.dto;

import com.example.kiostep.cafe.domain.MenuCategory;

/** F-C01 분류 응답. 앱 MenuCategory(id, name)와 동일. */
public record CategoryResponse(String id, String name) {
    public static CategoryResponse from(MenuCategory c) {
        return new CategoryResponse(c.getId(), c.getName());
    }
}
