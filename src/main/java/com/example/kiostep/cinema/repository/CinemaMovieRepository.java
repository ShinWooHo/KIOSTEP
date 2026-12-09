package com.example.kiostep.cinema.repository;

import com.example.kiostep.cinema.domain.CinemaMovie;
import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface CinemaMovieRepository extends JpaRepository<CinemaMovie, Long> {
    boolean existsBySnapshotDate(LocalDate snapshotDate);

    // 한 쿼리에서 최신 집계일과 목록을 함께 고른다. 포스터가 없는 순위는 비워 둔다.
    @Query("""
            select m from CinemaMovie m
            where m.snapshotDate = (select max(d.snapshotDate) from CinemaMovie d)
            order by m.rank
            """)
    List<CinemaMovie> findLatest();
}
