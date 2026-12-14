package com.example.kiostep.credit.repository;

import com.example.kiostep.credit.domain.CreditEntry;
import com.example.kiostep.credit.domain.CreditType;
import java.time.LocalDateTime;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CreditEntryRepository extends JpaRepository<CreditEntry, Long> {

    /** F-CR01 회원이 지금 가진 크레딧(기록의 합). 기록이 없으면 0. */
    @Query("select coalesce(sum(e.amount), 0) from CreditEntry e where e.member.id = :memberId")
    int balanceOf(@Param("memberId") Long memberId);

    /** F-CR01 한 회원의 크레딧 기록, 최근 것부터. */
    List<CreditEntry> findByMemberIdOrderByIdDesc(Long memberId);

    /** F-CR02 [since] 뒤로 이 종류의 기록이 있는지(오늘 이미 받았는지 볼 때 쓴다). */
    boolean existsByMemberIdAndTypeAndCreatedAtGreaterThanEqual(
            Long memberId, CreditType type, LocalDateTime since);
}
