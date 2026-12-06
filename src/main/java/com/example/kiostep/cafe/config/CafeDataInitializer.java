package com.example.kiostep.cafe.config;

import com.example.kiostep.cafe.domain.MenuCategory;
import com.example.kiostep.cafe.domain.MenuItem;
import com.example.kiostep.cafe.repository.MenuCategoryRepository;
import com.example.kiostep.cafe.repository.MenuItemRepository;
import java.util.Comparator;
import java.util.List;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * F-C04 메뉴 시드. 메뉴와 분류를 {@link CafeMenuData}의 내용으로 맞춘다.
 * 메뉴는 코드가 기준이다(DB에서 따로 고친 메뉴는 다음에 켤 때 되돌아간다).
 * 지난 주문은 메뉴 이름과 값을 따로 적어 두므로 메뉴가 바뀌어도 그대로 남는다.
 *
 * <p>DB가 이미 코드와 같으면 아무것도 하지 않는다. 예전에는 켤 때마다 120여 개 메뉴를
 * 지우고 하나씩 다시 넣어(메뉴마다 SELECT와 INSERT) 서버가 켜지는 데 오래 걸렸다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class CafeDataInitializer implements CommandLineRunner {

    private final MenuCategoryRepository categoryRepository;
    private final MenuItemRepository menuItemRepository;

    @Override
    @Transactional
    public void run(String... args) {
        if (sameCategories(categoryRepository.findAll(), CafeMenuData.CATEGORIES)
                && sameItems(menuItemRepository.findAll(), CafeMenuData.ITEMS)) {
            log.info("카페 메뉴가 코드와 같아 그대로 둡니다 ({}개).", CafeMenuData.ITEMS.size());
            return;
        }
        menuItemRepository.deleteAllInBatch();
        categoryRepository.deleteAllInBatch();
        categoryRepository.saveAll(CafeMenuData.CATEGORIES);
        menuItemRepository.saveAll(CafeMenuData.ITEMS);
        log.info("카페 메뉴를 코드 내용으로 새로 넣었습니다 ({}개).", CafeMenuData.ITEMS.size());
    }

    static boolean sameCategories(List<MenuCategory> db, List<MenuCategory> code) {
        return keys(db.stream().map(CafeDataInitializer::key).toList())
                .equals(keys(code.stream().map(CafeDataInitializer::key).toList()));
    }

    static boolean sameItems(List<MenuItem> db, List<MenuItem> code) {
        return keys(db.stream().map(CafeDataInitializer::key).toList())
                .equals(keys(code.stream().map(CafeDataInitializer::key).toList()));
    }

    private static List<String> keys(List<String> keys) {
        return keys.stream().sorted(Comparator.naturalOrder()).toList();
    }

    private static String key(MenuCategory c) {
        return String.join("|", c.getId(), c.getBrandId(), c.getName(), String.valueOf(c.getSortOrder()));
    }

    private static String key(MenuItem m) {
        return String.join("|", m.getId(), m.getBrandId(), m.getCategoryId(), m.getName(),
                String.valueOf(m.getPrice()), String.valueOf(m.getIcedExtra()),
                String.valueOf(m.getEmoji()), String.valueOf(m.getArt()),
                String.valueOf(m.isHasTemperature()), String.valueOf(m.isFood()),
                String.valueOf(m.isPopular()), String.valueOf(m.isSoldOut()));
    }
}
