package com.example.kiostep.cafe.controller;

import com.example.kiostep.cafe.dto.CategoryResponse;
import com.example.kiostep.cafe.dto.MenuItemResponse;
import com.example.kiostep.cafe.dto.OrderRequest;
import com.example.kiostep.cafe.dto.OrderResponse;
import com.example.kiostep.cafe.service.CafeService;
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

/** 카페 키오스크 API. brand는 paik(빽다방) / mega(메가MGC커피) / compose(컴포즈커피). */
@Tag(name = "Cafe", description = "카페 키오스크(메뉴·모의 주문)")
@RestController
@RequestMapping("/api/cafe")
@RequiredArgsConstructor
public class CafeController {

    private final CafeService cafeService;

    /** F-C01 메뉴 분류 조회. brand를 주면 그 카페 것만. */
    @Operation(summary = "메뉴 분류 목록")
    @GetMapping("/categories")
    public List<CategoryResponse> categories(@RequestParam(required = false) String brand) {
        return cafeService.getCategories(brand);
    }

    /** F-C02 메뉴 목록 조회. brand를 주면 그 카페 것만. */
    @Operation(summary = "메뉴 목록")
    @GetMapping("/menu")
    public List<MenuItemResponse> menu(@RequestParam(required = false) String brand) {
        return cafeService.getMenu(brand);
    }

    /** F-C03 모의 주문 생성(가상 결제) */
    @Operation(summary = "모의 주문 생성")
    @PostMapping("/orders")
    @ResponseStatus(HttpStatus.CREATED)
    public OrderResponse createOrder(@Valid @RequestBody OrderRequest request) {
        return cafeService.createOrder(request);
    }
}
