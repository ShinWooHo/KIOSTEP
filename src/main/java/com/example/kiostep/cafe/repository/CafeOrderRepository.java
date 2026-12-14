package com.example.kiostep.cafe.repository;

import com.example.kiostep.cafe.domain.CafeOrder;
import org.springframework.data.jpa.repository.JpaRepository;

/** F-C03 주문 저장소 */
public interface CafeOrderRepository extends JpaRepository<CafeOrder, Long> {
}
