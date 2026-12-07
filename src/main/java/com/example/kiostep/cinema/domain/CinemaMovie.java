package com.example.kiostep.cinema.domain;

import com.example.kiostep.cinema.CinemaService.Movie;
import jakarta.persistence.*;
import java.time.LocalDate;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 한 집계일의 KOBIS 순위와 그 작품에 일치하는 TMDB 정보. */
@Entity
@Table(name = "cinema_movie", uniqueConstraints = @UniqueConstraint(
        name = "uk_cinema_snapshot_rank", columnNames = {"snapshot_date", "rank_no"}))
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class CinemaMovie {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "snapshot_date", nullable = false)
    private LocalDate snapshotDate;

    @Column(name = "rank_no", nullable = false)
    private int rank;

    @Column(nullable = false)
    private String title;

    @Column(name = "open_date", nullable = false)
    private LocalDate openDate;

    @Column(nullable = false)
    private long audience;

    @Column(name = "poster_url", length = 512, nullable = false)
    private String posterUrl;

    @Column(name = "tmdb_id")
    private Integer tmdbId;

    @Column(name = "runtime_minutes")
    private Integer runtimeMinutes;

    public CinemaMovie(LocalDate snapshotDate, Movie movie) {
        this.snapshotDate = snapshotDate;
        rank = movie.rank();
        title = movie.title();
        openDate = LocalDate.parse(movie.openDate());
        audience = movie.audience();
        posterUrl = movie.posterUrl();
        tmdbId = movie.tmdbId();
        runtimeMinutes = movie.runtimeMinutes();
    }

    public Movie toMovie() {
        return new Movie(rank, title, openDate.toString(), audience, "kobis", posterUrl, tmdbId, runtimeMinutes);
    }
}
