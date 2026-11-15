package com.example.kiostep.cafe.config;

import com.example.kiostep.cafe.domain.MenuCategory;
import com.example.kiostep.cafe.domain.MenuItem;
import com.example.kiostep.cafe.repository.MenuCategoryRepository;
import com.example.kiostep.cafe.repository.MenuItemRepository;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.CommandLineRunner;
import org.springframework.stereotype.Component;

/**
 * F-C04 초기 메뉴 시드. 앱의 MockCafeData와 동일한 구성으로 DB를 채운다.
 * 이미 데이터가 있으면 건너뛴다.
 */
@Component
@RequiredArgsConstructor
public class CafeDataInitializer implements CommandLineRunner {

    private final MenuCategoryRepository categoryRepository;
    private final MenuItemRepository menuItemRepository;

    @Override
    public void run(String... args) {
        if (categoryRepository.count() > 0) {
            return;
        }

        categoryRepository.saveAll(List.of(
                new MenuCategory("coffee", "커피", 1),
                new MenuCategory("tea", "차", 2),
                new MenuCategory("drink", "음료", 3),
                new MenuCategory("dessert", "디저트", 4)
        ));

        menuItemRepository.saveAll(List.of(
                item("americano", "coffee", "아메리카노", 3000, "☕", true, true, false),
                item("latte", "coffee", "카페라떼", 3800, "🥛", true, true, false),
                item("vanilla", "coffee", "바닐라라떼", 4300, "🍦", true, false, false),
                item("mocha", "coffee", "카페모카", 4500, "🍫", true, false, false),
                item("decaf", "coffee", "디카페인 아메리카노", 3500, "🌙", true, false, false),
                item("green", "tea", "녹차", 3500, "🍵", true, false, false),
                item("citron", "tea", "유자차", 4000, "🍋", true, true, false),
                item("jujube", "tea", "대추차", 4500, "🫖", true, false, false),
                item("ginger", "tea", "생강차", 4500, "🫚", true, false, true),
                item("choco", "drink", "초코라떼", 4000, "🍫", true, false, false),
                item("strawberry", "drink", "딸기라떼", 4800, "🍓", true, false, false),
                item("ade", "drink", "레몬에이드", 4500, "🍋", false, false, false),
                item("cake", "dessert", "치즈케이크", 5500, "🍰", false, false, false),
                item("bread", "dessert", "소금빵", 3200, "🥐", false, false, false),
                item("cookie", "dessert", "쿠키", 2500, "🍪", false, false, false)
        ));
    }

    private MenuItem item(String id, String categoryId, String name, int price,
                          String emoji, boolean hasTemperature, boolean popular, boolean soldOut) {
        return MenuItem.builder()
                .id(id).categoryId(categoryId).name(name).price(price).emoji(emoji)
                .hasTemperature(hasTemperature).popular(popular).soldOut(soldOut)
                .build();
    }
}
