package com.example.kiostep.cafe.service;

import com.example.kiostep.cafe.config.CafeMenuData;
import com.example.kiostep.cafe.domain.CafeOrder;
import com.example.kiostep.cafe.domain.DiningOption;
import com.example.kiostep.cafe.domain.MenuItem;
import com.example.kiostep.cafe.domain.OrderLine;
import com.example.kiostep.cafe.dto.CategoryResponse;
import com.example.kiostep.cafe.dto.MenuItemResponse;
import com.example.kiostep.cafe.dto.OrderRequest;
import com.example.kiostep.cafe.dto.OrderResponse;
import com.example.kiostep.cafe.repository.CafeOrderRepository;
import com.example.kiostep.cafe.repository.MenuCategoryRepository;
import com.example.kiostep.cafe.repository.MenuItemRepository;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import java.util.Comparator;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 카페 키오스크 서비스.
 * F-C01 분류 조회 / F-C02 메뉴 조회 / F-C03 모의 주문.
 */
@Service
@RequiredArgsConstructor
public class CafeService {

    private final MenuCategoryRepository categoryRepository;
    private final MenuItemRepository menuItemRepository;
    private final CafeOrderRepository orderRepository;
    private final MemberRepository memberRepository;

    /** F-C01 분류 목록. brandId가 있으면 그 카페 것만, 없으면 모두. */
    @Transactional(readOnly = true)
    public List<CategoryResponse> getCategories(String brandId) {
        return (brandId == null
                ? categoryRepository.findAllByOrderByBrandIdAscSortOrderAsc()
                : categoryRepository.findByBrandIdOrderBySortOrderAsc(brandId))
                .stream().map(CategoryResponse::from).toList();
    }

    /** F-C02 메뉴. brandId가 있으면 그 카페 것만, 없으면 모두. 시드에 적힌 순서대로 돌려준다. */
    @Transactional(readOnly = true)
    public List<MenuItemResponse> getMenu(String brandId) {
        List<String> order = CafeMenuData.ITEMS.stream().map(MenuItem::getId).toList();
        List<MenuItem> items = brandId == null
                ? menuItemRepository.findAll()
                : menuItemRepository.findByBrandId(brandId);
        return items.stream()
                .sorted(Comparator.comparingInt((MenuItem m) -> order.indexOf(m.getId())))
                .map(MenuItemResponse::from).toList();
    }

    /** F-C03 모의 주문 생성(가상 결제). 단가는 서버가 다시 계산한다(차가운 것이 더 비싼 메뉴가 있다). */
    @Transactional
    public OrderResponse createOrder(OrderRequest request) {
        DiningOption dining = parseDining(request.dining());
        Member member = request.memberId() == null ? null
                : memberRepository.findById(request.memberId())
                        .orElseThrow(() -> new IllegalArgumentException(
                                "없는 회원입니다: " + request.memberId()));
        CafeOrder order = new CafeOrder(dining, member);

        for (OrderRequest.Line line : request.lines()) {
            MenuItem item = menuItemRepository.findById(line.menuItemId())
                    .orElseThrow(() -> new IllegalArgumentException(
                            "없는 메뉴입니다: " + line.menuItemId()));
            if (item.isSoldOut()) {
                throw new IllegalArgumentException("품절된 메뉴입니다: " + item.getName());
            }
            int qty = Math.max(1, line.quantity());
            // 온도를 고르는 메뉴는 고르지 않고 오면 따뜻한 것으로 본다.
            String temperature = !item.isHasTemperature() ? null
                    : "iced".equals(line.temperature()) ? "iced" : "hot";
            int unitPrice = item.getPrice()
                    + ("iced".equals(temperature) ? item.getIcedExtra() : 0);

            // 크기는 고르지 않으므로 남기지 않는다.
            order.addLine(new OrderLine(
                    item.getId(), item.getName(), temperature, null, qty, unitPrice));
        }

        return OrderResponse.from(orderRepository.save(order));
    }

    private DiningOption parseDining(String value) {
        try {
            return DiningOption.valueOf(value);
        } catch (IllegalArgumentException | NullPointerException e) {
            throw new IllegalArgumentException("매장/포장 값이 올바르지 않습니다: " + value);
        }
    }
}
