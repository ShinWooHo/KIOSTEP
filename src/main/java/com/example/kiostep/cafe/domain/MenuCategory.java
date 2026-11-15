package com.example.kiostep.cafe.domain;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * F-C01 메뉴 분류. 앱의 MenuCategory(id, name)와 1:1로 맞춘다.
 */
@Entity
@Table(name = "cafe_category")
@Getter
@NoArgsConstructor
@AllArgsConstructor
public class MenuCategory {

    /** 앱과 동일한 문자열 키(coffee, tea, ...) */
    @Id
    private String id;

    private String name;

    /** 화면 노출 순서 */
    private int sortOrder;
}
