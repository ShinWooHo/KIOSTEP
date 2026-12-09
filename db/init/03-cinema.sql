-- 새 Docker 볼륨은 자동 실행한다. 기존 DB에서도 영화 테이블만 별도로 추가할 수 있다.
-- KOBIS 집계일별로 TMDB 포스터까지 확인된 실제 작품만 저장한다.
CREATE TABLE IF NOT EXISTS cinema_movie
(
    id              BIGINT       NOT NULL AUTO_INCREMENT,
    snapshot_date   DATE         NOT NULL,
    rank_no         INT          NOT NULL,
    title           VARCHAR(255) NOT NULL,
    open_date       DATE         NOT NULL,
    audience        BIGINT       NOT NULL,
    poster_url      VARCHAR(512) NOT NULL,
    tmdb_id         INT          NULL,
    runtime_minutes INT          NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uk_cinema_snapshot_rank (snapshot_date, rank_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
