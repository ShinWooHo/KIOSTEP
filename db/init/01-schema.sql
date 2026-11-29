-- KIOSTEP 초기 테이블 (docker compose 첫 실행 시 자동 실행)
SET NAMES utf8mb4;

-- ── 회원 ─────────────────────────────────────────────
CREATE TABLE member
(
    id            BIGINT       NOT NULL AUTO_INCREMENT,
    birth_year    INT NULL,
    created_at    DATETIME(6)  NULL,
    login_id      VARCHAR(30)  NOT NULL,
    name          VARCHAR(30)  NOT NULL,
    password_hash VARCHAR(100) NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uk_member_login_id (login_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── 카페 ─────────────────────────────────────────────
CREATE TABLE cafe_category
(
    id         VARCHAR(255) NOT NULL,
    name       VARCHAR(255) NULL,
    sort_order INT          NOT NULL,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE cafe_menu_item
(
    id              VARCHAR(255) NOT NULL,
    category_id     VARCHAR(255) NULL,
    emoji           VARCHAR(255) NULL,
    has_temperature BIT(1) NULL,
    name            VARCHAR(255) NULL,
    is_popular      BIT(1) NULL,
    price           INT          NOT NULL,
    sold_out        BIT(1) NULL,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE cafe_order
(
    id          BIGINT NOT NULL AUTO_INCREMENT,
    member_id   BIGINT NULL,
    created_at  DATETIME(6) NULL,
    dining      ENUM('DINE_IN','TAKE_OUT') NULL,
    total_price INT    NOT NULL,
    PRIMARY KEY (id),
    KEY idx_cafe_order_member (member_id),
    CONSTRAINT fk_cafe_order_member FOREIGN KEY (member_id) REFERENCES member (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE cafe_order_line
(
    id           BIGINT NOT NULL AUTO_INCREMENT,
    menu_item_id VARCHAR(255) NULL,
    menu_name    VARCHAR(255) NULL,
    quantity     INT    NOT NULL,
    size         VARCHAR(255) NULL,
    temperature  VARCHAR(255) NULL,
    unit_price   INT    NOT NULL,
    order_id     BIGINT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_cafe_order_line_order FOREIGN KEY (order_id) REFERENCES cafe_order (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ── 기차 ─────────────────────────────────────────────
CREATE TABLE train_city
(
    city_code VARCHAR(5)  NOT NULL,
    city_name VARCHAR(30) NOT NULL,
    PRIMARY KEY (city_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE train_station
(
    id         VARCHAR(20) NOT NULL,
    name       VARCHAR(30) NOT NULL,
    city_code  VARCHAR(5)  NOT NULL,
    is_major   BIT(1)      NOT NULL DEFAULT 0,
    sort_order INT         NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    CONSTRAINT fk_train_station_city FOREIGN KEY (city_code) REFERENCES train_city (city_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE train_schedule
(
    id                BIGINT      NOT NULL AUTO_INCREMENT,
    run_date          DATE        NOT NULL,
    train_no          VARCHAR(10) NOT NULL,
    train_grade       VARCHAR(30) NOT NULL,
    depart_station_id VARCHAR(20) NOT NULL,
    arrive_station_id VARCHAR(20) NOT NULL,
    depart_at         DATETIME    NOT NULL,
    arrive_at         DATETIME    NOT NULL,
    adult_price       INT         NOT NULL,
    seats_left        INT         NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_train_schedule (run_date, train_no, depart_station_id, arrive_station_id),
    KEY               idx_train_schedule_route (depart_station_id, arrive_station_id, run_date),
    CONSTRAINT fk_train_schedule_depart FOREIGN KEY (depart_station_id) REFERENCES train_station (id),
    CONSTRAINT fk_train_schedule_arrive FOREIGN KEY (arrive_station_id) REFERENCES train_station (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE train_reservation
(
    id                  BIGINT      NOT NULL AUTO_INCREMENT,
    member_id           BIGINT NULL,
    schedule_id         BIGINT      NOT NULL,
    train_no            VARCHAR(10) NOT NULL,
    train_grade         VARCHAR(30) NOT NULL,
    depart_station_name VARCHAR(30) NOT NULL,
    arrive_station_name VARCHAR(30) NOT NULL,
    depart_at           DATETIME    NOT NULL,
    arrive_at           DATETIME    NOT NULL,
    adults              INT         NOT NULL DEFAULT 0,
    children            INT         NOT NULL DEFAULT 0,
    seniors             INT         NOT NULL DEFAULT 0,
    total_price         INT         NOT NULL,
    created_at          DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    KEY                 idx_train_reservation_member (member_id),
    CONSTRAINT fk_train_reservation_member FOREIGN KEY (member_id) REFERENCES member (id),
    CONSTRAINT fk_train_reservation_schedule FOREIGN KEY (schedule_id) REFERENCES train_schedule (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- ── 미션 ─────────────────────────────────────────────
CREATE TABLE mission_result
(
    id            BIGINT       NOT NULL AUTO_INCREMENT,
    member_id     BIGINT       NULL,
    mission_id    VARCHAR(30)  NOT NULL,
    business_type VARCHAR(20)  NOT NULL,
    success       BIT(1)       NOT NULL,
    elapsed_sec   INT          NOT NULL,
    fail_reason   VARCHAR(500) NULL,
    cafe_order_id BIGINT       NULL,
    input_mode    VARCHAR(10)  NULL,
    created_at    DATETIME(6)  NULL,
    PRIMARY KEY (id),
    KEY idx_mission_result_member (member_id),
    CONSTRAINT fk_mission_result_member FOREIGN KEY (member_id) REFERENCES member (id),
    CONSTRAINT fk_mission_result_cafe_order FOREIGN KEY (cafe_order_id) REFERENCES cafe_order (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;



-- 미션 단계별 기록 (머문 시간, 실수, 누른 횟수, 음성 시도/성공)
CREATE TABLE mission_step_log
(
    id                BIGINT      NOT NULL AUTO_INCREMENT,
    mission_result_id BIGINT      NOT NULL,
    step_order        INT         NOT NULL,
    step_name         VARCHAR(20) NOT NULL,
    duration_ms       INT         NOT NULL,
    mistake_count     INT         NOT NULL DEFAULT 0,
    touch_count       INT         NOT NULL DEFAULT 0,
    voice_try         INT         NOT NULL DEFAULT 0,
    voice_ok          INT         NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    KEY idx_mission_step_log_result (mission_result_id),
    CONSTRAINT fk_mission_step_log_result FOREIGN KEY (mission_result_id) REFERENCES mission_result (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;