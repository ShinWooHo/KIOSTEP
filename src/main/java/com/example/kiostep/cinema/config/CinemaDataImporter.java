package com.example.kiostep.cinema.config;

import com.example.kiostep.cinema.CinemaService;
import com.example.kiostep.cinema.client.KobisCinemaClient;
import com.example.kiostep.cinema.domain.CinemaMovie;
import com.example.kiostep.cinema.repository.CinemaMovieRepository;
import java.time.LocalDate;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.dao.DataAccessException;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 수집 서버에서만 실행한다. 외부 통신을 마친 뒤 하루치 전체를 한 트랜잭션으로 저장한다. */
@Slf4j
@Component
@RequiredArgsConstructor
@EnableScheduling
@ConditionalOnProperty(name = "cinema.import-on-start", havingValue = "true")
public class CinemaDataImporter implements CommandLineRunner {
    private final KobisCinemaClient client;
    private final CinemaMovieRepository repository;

    @Override
    public void run(String... args) {
        importYesterday();
    }

    // 장시간 실행 중에도 전날 일별 박스오피스를 갱신한다. 이미 저장한 날짜는 다시 호출하지 않는다.
    @Scheduled(cron = "0 0 6,12,18 * * *", zone = "Asia/Seoul")
    public synchronized void importYesterday() {
        LocalDate day = LocalDate.now(CinemaService.KOREA).minusDays(1);
        if (repository.existsBySnapshotDate(day)) {
            return;
        }
        var movies = client.fetch(day);
        if (movies.isEmpty()) {
            log.warn("영화 {} 수집 결과가 없어 기존 DB를 유지합니다.", day);
            return;
        }
        var rows = movies.stream().map(movie -> new CinemaMovie(day, movie)).toList();
        try {
            // JpaRepository.saveAll은 전체 목록을 한 번에 커밋한다. (집계일, 순위)는 유일하다.
            repository.saveAll(rows);
            log.info("영화 {} 박스오피스 {}편 저장 완료", day, rows.size());
        } catch (DataAccessException e) {
            log.warn("영화 {} 저장 실패, 기존 DB를 유지합니다. ({})", day, e.getClass().getSimpleName());
        }
    }
}
