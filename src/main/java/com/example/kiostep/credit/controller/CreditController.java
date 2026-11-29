package com.example.kiostep.credit.controller;

import com.example.kiostep.credit.dto.CreditResponse;
import com.example.kiostep.credit.dto.ShopDtos;
import com.example.kiostep.credit.service.CreditService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 크레딧·크레딧샵 API. */
@Tag(name = "Credit", description = "크레딧과 크레딧샵")
@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class CreditController {

    private final CreditService creditService;

    /** F-CR01 내 크레딧과 기록 */
    @Operation(summary = "내 크레딧과 기록")
    @GetMapping("/credits")
    public CreditResponse credits(@RequestParam Long memberId) {
        return creditService.getCredit(memberId);
    }

    /** F-CR03 크레딧샵 교환권 목록 */
    @Operation(summary = "크레딧샵 교환권 목록")
    @GetMapping("/shop/products")
    public List<ShopDtos.Product> products() {
        return creditService.getProducts();
    }

    /** F-CR03 크레딧을 교환권으로 바꾸기(시연용, 실제 발급 없음) */
    @Operation(summary = "크레딧을 교환권으로 바꾸기")
    @PostMapping("/shop/exchange")
    @ResponseStatus(HttpStatus.CREATED)
    public ShopDtos.ExchangeResponse exchange(@Valid @RequestBody ShopDtos.ExchangeRequest request) {
        return creditService.exchange(request);
    }
}
