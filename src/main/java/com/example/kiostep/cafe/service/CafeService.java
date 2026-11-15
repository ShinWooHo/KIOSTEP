package com.example.kiostep.cafe.service;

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

    /** 사이즈 추가금: 크게 +500원 (앱 CupSize와 동일) */
    private static final int LARGE_EXTRA = 500;

    private final MenuCategoryRepository categoryRepository;
    private final MenuItemRepository menuItemRepository;
    private final CafeOrderRepository orderRepository;
    private final MemberRepository memberRepository;

    /** F-C01 분류 목록 */
    @Transactional(readOnly = true)
    public List<CategoryResponse> getCategories() {
        return categoryRepository.findAllByOrderBySortOrderAsc()
                .stream().map(CategoryResponse::from).toList();
    }

    /** F-C02 전체 메뉴 */
    @Transactional(readOnly = true)
    public List<MenuItemResponse> getMenu() {
        return menuItemRepository.findAll()
                .stream().map(MenuItemResponse::from).toList();
    }

    /** F-C03 모의 주문 생성(가상 결제). 단가는 서버가 다시 계산한다. */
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
            int unitPrice = item.getPrice() + sizeExtra(line.size());
            String temperature = item.isHasTemperature() ? line.temperature() : null;

            order.addLine(new OrderLine(
                    item.getId(), item.getName(), temperature,
                    line.size(), qty, unitPrice));
        }

        return OrderResponse.from(orderRepository.save(order));
    }

    private int sizeExtra(String size) {
        return "large".equals(size) ? LARGE_EXTRA : 0;
    }

    private DiningOption parseDining(String value) {
        try {
            return DiningOption.valueOf(value);
        } catch (IllegalArgumentException | NullPointerException e) {
            throw new IllegalArgumentException("매장/포장 값이 올바르지 않습니다: " + value);
        }
    }
}
