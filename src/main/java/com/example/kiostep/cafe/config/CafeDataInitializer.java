package com.example.kiostep.cafe.config;

import com.example.kiostep.cafe.repository.MenuCategoryRepository;
import com.example.kiostep.cafe.repository.MenuItemRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * F-C04 메뉴 시드. 서버를 켤 때마다 메뉴와 분류를 {@link CafeMenuData}의 내용으로 맞춘다.
 * 메뉴는 코드가 기준이다(DB에서 따로 고친 메뉴는 다음에 켤 때 되돌아간다).
 * 지난 주문은 메뉴 이름과 값을 따로 적어 두므로 메뉴가 바뀌어도 그대로 남는다.
 */
@Component
@RequiredArgsConstructor
public class CafeDataInitializer implements CommandLineRunner {

    private final MenuCategoryRepository categoryRepository;
    private final MenuItemRepository menuItemRepository;

    @Override
    @Transactional
    public void run(String... args) {
        menuItemRepository.deleteAllInBatch();
        categoryRepository.deleteAllInBatch();
        categoryRepository.saveAll(CafeMenuData.CATEGORIES);
        menuItemRepository.saveAll(CafeMenuData.ITEMS);
    }
}
