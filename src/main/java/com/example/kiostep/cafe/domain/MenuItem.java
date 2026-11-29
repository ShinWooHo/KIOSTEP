package com.example.kiostep.cafe.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.ColumnDefault;

/**
 * F-C02 메뉴 항목. 앱의 MenuItem 필드와 맞춘다.
 * 세 카페 모두 컵 크기는 고르지 않는다(큰 컵은 "메가리카노"처럼 따로 있는 메뉴다).
 */
@Entity
@Table(name = "cafe_menu_item")
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class MenuItem {

    /** 문자열 키(mega-americano, paik-latte, ...) */
    @Id
    private String id;

    /** 어느 카페의 메뉴인지(paik / mega / compose) */
    private String brandId;

    /** 소속 분류 키. 연습용이라 단순 문자열로 보관한다. */
    private String categoryId;

    private String name;

    /** 기본 값. 온도를 고르는 메뉴는 따뜻한 것의 값이다. */
    private int price;

    /** 차갑게 고르면 더 붙는 값(예: 아메리카노 +300). 온도에 따라 값이 같으면 0. */
    @Column(name = "iced_extra", nullable = false)
    @ColumnDefault("0")
    private int icedExtra;

    /** 이미지 대신 임시 아이콘(이모지) */
    private String emoji;

    /** 앱이 그려 둔 그림 가운데 어느 것을 쓸지(americano, latte, cake ...). 없으면 이모지를 쓴다. */
    private String art;

    /** 뜨겁게/차갑게 선택 가능 여부 */
    @Column(name = "has_temperature")
    private boolean hasTemperature;

    /** 먹을거리인지(빵·케이크 등). 먹을거리는 "잔"이 아니라 "개"로 센다. */
    @Column(nullable = false)
    @ColumnDefault("false")
    private boolean food;

    @Column(name = "is_popular")
    private boolean popular;

    @Column(name = "sold_out")
    private boolean soldOut;
}
