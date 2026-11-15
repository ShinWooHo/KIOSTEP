-- KIOSTEP 초기 데이터 (docker compose 첫 실행 시 01-schema.sql 다음에 자동 실행)
-- 기차 데이터(train_*)는 서버의 TAGO 가져오기로 채우므로 여기에 넣지 않는다.
SET NAMES utf8mb4;
SET
FOREIGN_KEY_CHECKS = 0;

-- ── 카페 분류 (팀원 CafeDataInitializer와 동일) ──
INSERT INTO cafe_category (id, name, sort_order)
VALUES ('coffee', '커피', 1),
       ('tea', '차', 2),
       ('drink', '음료', 3),
       ('dessert', '디저트', 4);

-- ── 카페 메뉴 ──
INSERT INTO cafe_menu_item (id, category_id, emoji, has_temperature, name, is_popular, price, sold_out)
VALUES ('americano', 'coffee', '☕', 1, '아메리카노', 1, 3000, 0),
       ('latte', 'coffee', '🥛', 1, '카페라떼', 1, 3800, 0),
       ('vanilla', 'coffee', '🍦', 1, '바닐라라떼', 0, 4300, 0),
       ('mocha', 'coffee', '🍫', 1, '카페모카', 0, 4500, 0),
       ('decaf', 'coffee', '🌙', 1, '디카페인 아메리카노', 0, 3500, 0),
       ('green', 'tea', '🍵', 1, '녹차', 0, 3500, 0),
       ('citron', 'tea', '🍋', 1, '유자차', 1, 4000, 0),
       ('jujube', 'tea', '🫖', 1, '대추차', 0, 4500, 0),
       ('ginger', 'tea', '🫚', 1, '생강차', 0, 4500, 1),
       ('choco', 'drink', '🍫', 1, '초코라떼', 0, 4000, 0),
       ('strawberry', 'drink', '🍓', 1, '딸기라떼', 0, 4800, 0),
       ('ade', 'drink', '🍋', 0, '레몬에이드', 0, 4500, 0),
       ('cake', 'dessert', '🍰', 0, '치즈케이크', 0, 5500, 0),
       ('bread', 'dessert', '🥐', 0, '소금빵', 0, 3200, 0),
       ('cookie', 'dessert', '🍪', 0, '쿠키', 0, 2500, 0);

SET
FOREIGN_KEY_CHECKS = 1;