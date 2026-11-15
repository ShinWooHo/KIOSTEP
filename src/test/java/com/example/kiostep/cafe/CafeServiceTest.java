package com.example.kiostep.cafe;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.example.kiostep.cafe.dto.CategoryResponse;
import com.example.kiostep.cafe.dto.MenuItemResponse;
import com.example.kiostep.cafe.dto.OrderRequest;
import com.example.kiostep.cafe.dto.OrderResponse;
import com.example.kiostep.cafe.service.CafeService;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * 카페 서비스 테스트.
 * F-C01 분류 / F-C02 메뉴 / F-C03 주문 / F-C04 시드.
 */
@SpringBootTest
class CafeServiceTest {

    @Autowired
    CafeService cafeService;

    @Test
    void F_C04_시드_데이터가_채워진다() {
        List<CategoryResponse> categories = cafeService.getCategories();
        List<MenuItemResponse> menu = cafeService.getMenu();

        assertThat(categories).hasSize(4);
        assertThat(categories.get(0).id()).isEqualTo("coffee"); // sortOrder 순
        assertThat(menu).hasSize(15);
    }

    @Test
    void F_C03_주문하면_합계가_서버에서_계산된다() {
        // 아메리카노(3000) 크게(+500) 2잔 = 7000, 쿠키(2500) 1개 = 2500 → 9500
        OrderRequest request = new OrderRequest("TAKE_OUT", List.of(
                new OrderRequest.Line("americano", "iced", "large", 2),
                new OrderRequest.Line("cookie", null, "regular", 1)
        ));

        OrderResponse res = cafeService.createOrder(request);

        assertThat(res.orderId()).isNotNull();
        assertThat(res.dining()).isEqualTo("TAKE_OUT");
        assertThat(res.totalCount()).isEqualTo(3);
        assertThat(res.totalPrice()).isEqualTo(9500);
    }

    @Test
    void F_C03_품절_메뉴는_주문할_수_없다() {
        OrderRequest request = new OrderRequest("DINE_IN", List.of(
                new OrderRequest.Line("ginger", "hot", "regular", 1) // ginger=품절
        ));

        assertThatThrownBy(() -> cafeService.createOrder(request))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("품절");
    }
}
