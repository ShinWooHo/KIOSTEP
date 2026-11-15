package com.example.kiostep.cafe.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * F-C02 메뉴 항목. 앱의 MenuItem 필드와 맞춘다.
 */
@Entity
@Table(name = "cafe_menu_item")
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class MenuItem {

    /** 앱과 동일한 문자열 키(americano, latte, ...) */
    @Id
    private String id;

    /** 소속 분류 키(coffee 등). 연습용이라 단순 문자열로 보관한다. */
    private String categoryId;

    private String name;

    private int price;

    /** 이미지 대신 임시 아이콘(이모지) */
    private String emoji;

    /** 뜨겁게/차갑게 선택 가능 여부 */
    @Column(name = "has_temperature")
    private boolean hasTemperature;

    @Column(name = "is_popular")
    private boolean popular;

    @Column(name = "sold_out")
    private boolean soldOut;
}
