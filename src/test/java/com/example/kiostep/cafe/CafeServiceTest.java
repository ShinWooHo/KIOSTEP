package com.example.kiostep.cafe;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.example.kiostep.cafe.config.CafeDataInitializer;
import com.example.kiostep.cafe.config.CafeMenuData;
import com.example.kiostep.cafe.domain.MenuItem;
import com.example.kiostep.cafe.dto.CategoryResponse;
import com.example.kiostep.cafe.dto.MenuItemResponse;
import com.example.kiostep.cafe.dto.OrderRequest;
import com.example.kiostep.cafe.dto.OrderResponse;
import com.example.kiostep.cafe.repository.CafeOrderRepository;
import com.example.kiostep.cafe.repository.MenuItemRepository;
import com.example.kiostep.cafe.service.CafeService;
import com.example.kiostep.member.dto.SignupRequest;
import com.example.kiostep.member.service.MemberService;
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

    @Autowired
    MemberService memberService;

    @Autowired
    CafeOrderRepository orderRepository;

    @Autowired
    MenuItemRepository menuItemRepository;

    @Autowired
    CafeDataInitializer initializer;

    @Test
    void F_C04_세_카페의_메뉴가_채워진다() {
        assertThat(cafeService.getCategories(null)).hasSameSizeAs(CafeMenuData.CATEGORIES);
        assertThat(cafeService.getMenu(null)).hasSameSizeAs(CafeMenuData.ITEMS);

        for (String brand : CafeMenuData.BRANDS) {
            List<CategoryResponse> categories = cafeService.getCategories(brand);
            List<MenuItemResponse> menu = cafeService.getMenu(brand);

            assertThat(categories).isNotEmpty().allMatch(c -> brand.equals(c.brandId()));
            assertThat(categories.get(0).name()).isEqualTo("커피"); // sortOrder 순
            assertThat(menu).hasSizeGreaterThanOrEqualTo(30).allMatch(m -> brand.equals(m.brandId()));
            // 모든 메뉴는 그 카페의 분류에 들어 있고, 첫 메뉴는 아메리카노다(시드에 적힌 순서).
            assertThat(menu).allMatch(m -> categories.stream().anyMatch(c -> c.id().equals(m.categoryId())));
            assertThat(menu.get(0).name()).isEqualTo("아메리카노");
        }
    }

    @Test
    void F_C04_서버를_다시_켜도_메뉴가_겹쳐_쌓이지_않는다() {
        initializer.run();
        initializer.run();

        assertThat(menuItemRepository.count()).isEqualTo(CafeMenuData.ITEMS.size());
    }

    @Test
    void F_C02_카페마다_값이_다르고_차가운_것이_더_비싼_메뉴가_있다() {
        MenuItem mega = menuItemRepository.findById("mega-americano").orElseThrow();
        MenuItem compose = menuItemRepository.findById("compose-americano").orElseThrow();

        assertThat(mega.getPrice()).isEqualTo(1700);
        assertThat(mega.getIcedExtra()).isEqualTo(300);
        assertThat(compose.getPrice()).isEqualTo(1500);
        assertThat(compose.getIcedExtra()).isEqualTo(300);
        // 차가운 것만 파는 메뉴는 온도를 고르지 않는다.
        assertThat(menuItemRepository.findById("mega-megaricano").orElseThrow().isHasTemperature()).isFalse();
    }

    @Test
    void F_C03_주문하면_합계가_서버에서_계산된다() {
        // 메가 아메리카노 차갑게(1700+300) 2잔 = 4000, 따뜻하게(1700) 1잔, 치즈 케익(3500) 1개 → 9200
        OrderRequest request = new OrderRequest("TAKE_OUT", List.of(
                new OrderRequest.Line("mega-americano", "iced", null, 2),
                new OrderRequest.Line("mega-americano", "hot", null, 1),
                new OrderRequest.Line("mega-cheesecake", null, null, 1)
        ), null);

        OrderResponse res = cafeService.createOrder(request);

        assertThat(res.orderId()).isNotNull();
        assertThat(res.memberId()).isNull(); // 로그인 없이 주문
        assertThat(res.dining()).isEqualTo("TAKE_OUT");
        assertThat(res.totalCount()).isEqualTo(4);
        assertThat(res.totalPrice()).isEqualTo(9200);
    }

    @Test
    void F_C03_온도를_고르지_않는_메뉴는_온도와_크기를_남기지_않는다() {
        // 예전 앱이 보내던 크기 값과, 온도를 고르지 않는 메뉴에 붙어 온 온도는 버린다.
        Long orderId = cafeService.createOrder(new OrderRequest("DINE_IN", List.of(
                new OrderRequest.Line("mega-megaricano", "hot", "large", 1)
        ), null)).orderId();

        assertThat(orderRepository.findById(orderId).orElseThrow().getTotalPrice()).isEqualTo(3300);
        OrderResponse.Line line = cafeService.createOrder(new OrderRequest("DINE_IN", List.of(
                new OrderRequest.Line("mega-megaricano", "hot", "large", 1)
        ), null)).lines().get(0);
        assertThat(line.optionText()).isEmpty();
    }

    @Test
    void F_C03_없는_메뉴는_주문할_수_없다() {
        OrderRequest request = new OrderRequest("DINE_IN", List.of(
                new OrderRequest.Line("americano", "hot", null, 1) // 예전 메뉴 번호
        ), null);

        assertThatThrownBy(() -> cafeService.createOrder(request))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("없는 메뉴");
    }

    @Test
    void F_C03_로그인한_회원의_주문은_회원과_연결된다() {
        Long memberId = memberService.signup(
                new SignupRequest("orderuser", "pw1234", "주문회원", 1955)).memberId();
        OrderRequest request = new OrderRequest("DINE_IN", List.of(
                new OrderRequest.Line("paik-americano", "hot", null, 1)
        ), memberId);

        OrderResponse res = cafeService.createOrder(request);

        assertThat(res.memberId()).isEqualTo(memberId);
        assertThat(orderRepository.findById(res.orderId()).orElseThrow()
                .getMember().getId()).isEqualTo(memberId);
    }

    @Test
    void F_C03_없는_회원으로는_주문할_수_없다() {
        OrderRequest request = new OrderRequest("DINE_IN", List.of(
                new OrderRequest.Line("paik-americano", "hot", null, 1)
        ), 999_999L);

        assertThatThrownBy(() -> cafeService.createOrder(request))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("회원");
    }
}
