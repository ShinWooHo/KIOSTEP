package com.example.kiostep.cafe.config;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.kiostep.cafe.domain.MenuItem;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 켤 때 메뉴를 다시 넣을지: DB가 코드와 같으면 건너뛴다. */
class CafeDataInitializerTest {

    @Test
    void 순서만_다르면_같은_메뉴다() {
        List<MenuItem> reversed = new ArrayList<>(CafeMenuData.ITEMS);
        java.util.Collections.reverse(reversed);
        assertThat(CafeDataInitializer.sameItems(reversed, CafeMenuData.ITEMS)).isTrue();
        assertThat(CafeDataInitializer.sameCategories(CafeMenuData.CATEGORIES, CafeMenuData.CATEGORIES)).isTrue();
    }

    @Test
    void 값이_하나라도_다르거나_빠지면_다시_넣는다() {
        MenuItem first = CafeMenuData.ITEMS.get(0);
        MenuItem changed = MenuItem.builder()
                .id(first.getId()).brandId(first.getBrandId()).categoryId(first.getCategoryId())
                .name(first.getName()).price(first.getPrice() + 100).icedExtra(first.getIcedExtra())
                .emoji(first.getEmoji()).art(first.getArt()).hasTemperature(first.isHasTemperature())
                .food(first.isFood()).popular(first.isPopular()).soldOut(first.isSoldOut())
                .build();
        List<MenuItem> db = new ArrayList<>(CafeMenuData.ITEMS);
        db.set(0, changed);
        assertThat(CafeDataInitializer.sameItems(db, CafeMenuData.ITEMS)).isFalse();
        assertThat(CafeDataInitializer.sameItems(CafeMenuData.ITEMS.subList(1, CafeMenuData.ITEMS.size()),
                CafeMenuData.ITEMS)).isFalse();
        assertThat(CafeDataInitializer.sameItems(List.of(), CafeMenuData.ITEMS)).isFalse();
    }
}
