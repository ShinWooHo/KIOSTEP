package com.example.kiostep.cinema;

import com.example.kiostep.cinema.domain.CinemaMovie;
import com.example.kiostep.cinema.repository.CinemaMovieRepository;
import com.fasterxml.jackson.annotation.JsonIgnore;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 영화 목록과 미션은 DB에 저장된 가장 최근 집계일의 작품을 함께 사용한다. */
@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class CinemaService {
    public static final ZoneId KOREA = ZoneId.of("Asia/Seoul");
    private final CinemaMovieRepository repository;

    public record Movie(int rank, String title, String openDate, long audience, String source, String posterUrl,
                        @JsonIgnore Integer tmdbId, Integer runtimeMinutes) {
        public Movie(int rank, String title, String openDate, long audience, String source, String posterUrl) {
            this(rank, title, openDate, audience, source, posterUrl, null, null);
        }

        public Movie(int rank, String title, String openDate, long audience, String source) {
            this(rank, title, openDate, audience, source, null);
        }
    }

    public List<Movie> getMovies() {
        return repository.findLatest().stream().map(CinemaMovie::toMovie).toList();
    }

    /** 집계일이 오래되어도 회차·요금·마감 여부는 현재 한국 시각 기준으로 계산한다. */
    public CinemaSchedule schedule() {
        return CinemaSchedule.create(getMovies(), LocalDateTime.now(KOREA));
    }
}
