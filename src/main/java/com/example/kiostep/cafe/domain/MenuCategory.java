package com.example.kiostep.cafe.domain;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * F-C01 메뉴 분류. 카페(brandId)마다 분류가 따로 있다.
 */
@Entity
@Table(name = "cafe_category")
@Getter
@NoArgsConstructor
@AllArgsConstructor
public class MenuCategory {

    /** 문자열 키(mega-c1, paik-c2, ...) */
    @Id
    private String id;

    /** 어느 카페의 분류인지(paik / mega / compose) */
    private String brandId;

    private String name;

    /** 화면 노출 순서 */
    private int sortOrder;
}
