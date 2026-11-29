package com.example.kiostep.cafe.repository;

import com.example.kiostep.cafe.domain.MenuItem;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

/** F-C02 메뉴 저장소 */
public interface MenuItemRepository extends JpaRepository<MenuItem, String> {
    List<MenuItem> findByBrandId(String brandId);
}
