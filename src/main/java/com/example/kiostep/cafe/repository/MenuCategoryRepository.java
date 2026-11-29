package com.example.kiostep.cafe.repository;

import com.example.kiostep.cafe.domain.MenuCategory;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

/** F-C01 분류 저장소 */
public interface MenuCategoryRepository extends JpaRepository<MenuCategory, String> {
    List<MenuCategory> findAllByOrderByBrandIdAscSortOrderAsc();

    List<MenuCategory> findByBrandIdOrderBySortOrderAsc(String brandId);
}
