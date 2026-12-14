package com.example.kiostep.member.repository;

import com.example.kiostep.member.domain.Member;
import jakarta.persistence.LockModeType;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface MemberRepository extends JpaRepository<Member, Long> {

    Optional<Member> findByLoginId(String loginId);

    boolean existsByLoginId(String loginId);

    /**
     * 회원 한 명을 잠그고 읽는다. 크레딧을 주거나 쓸 때, 같은 회원의 요청이 겹쳐
     * 두 번 받거나 가진 것보다 많이 쓰는 일을 막는다.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select m from Member m where m.id = :id")
    Optional<Member> findForUpdate(@Param("id") Long id);
}
