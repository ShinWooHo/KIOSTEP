package com.example.kiostep.cafe.dto;

import com.example.kiostep.cafe.domain.CafeOrder;
import com.example.kiostep.cafe.domain.OrderLine;
import java.util.List;

/** F-C03 주문 결과 응답(가상 영수증). */
public record OrderResponse(
        Long orderId,
        Long memberId, // 로그인 없이 주문했으면 null
        String dining,
        int totalPrice,
        int totalCount,
        List<Line> lines
) {
    public record Line(String menuName, String optionText, int quantity, int lineTotal) {}

    public static OrderResponse from(CafeOrder o) {
        List<Line> ls = o.getLines().stream().map(OrderResponse::toLine).toList();
        int count = o.getLines().stream().mapToInt(OrderLine::getQuantity).sum();
        Long memberId = o.getMember() == null ? null : o.getMember().getId();
        return new OrderResponse(
                o.getId(), memberId, o.getDining().name(), o.getTotalPrice(), count, ls);
    }

    private static Line toLine(OrderLine l) {
        StringBuilder opt = new StringBuilder();
        if (l.getTemperature() != null && !l.getTemperature().isBlank()) {
            opt.append(temperatureLabel(l.getTemperature()));
        }
        if (l.getSize() != null && !l.getSize().isBlank()) {
            if (opt.length() > 0) opt.append(" · ");
            opt.append(sizeLabel(l.getSize()));
        }
        return new Line(l.getMenuName(), opt.toString(), l.getQuantity(), l.getLineTotal());
    }

    private static String temperatureLabel(String t) {
        return "hot".equals(t) ? "따뜻하게" : "iced".equals(t) ? "차갑게" : t;
    }

    private static String sizeLabel(String s) {
        return "large".equals(s) ? "크게" : "regular".equals(s) ? "보통" : s;
    }
}
