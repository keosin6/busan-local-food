-- =====================================================================
-- 009: restaurant.kakao_place_id 추가 (카카오 장소 ID, 초기 맛집 데이터의 중복 방지 기준)
--
-- 적용 순서: 001 → ... → 008 → 009. 010(초기 맛집 데이터)보다 먼저 실행한다.
-- 적용 전 확인:
--   1) SHOW CREATE TABLE restaurant; 로 kakao_place_id 컬럼이 없는지 확인한다. 이미 있으면 실행하지 않는다.
--   2) 운영 DB는 백업한 뒤 점검 시간에 적용한다.
-- 변경 내용: NULL을 허용하는 컬럼 하나와 UNIQUE 제약 하나를 더한다. 기존 행은 NULL로 남고 값이 바뀌지 않는다.
--   화면·API로 등록하는 맛집은 이 값을 쓰지 않는다 (NULL). UNIQUE는 NULL을 여러 개 허용한다.
-- 재실행 금지: 이미 컬럼이 있으면 실패한다.
-- 실패 시: SHOW CREATE TABLE restaurant; 로 컬럼과 제약 중 무엇이 생겼는지 확인하고 남은 문장만 실행한다.
--
-- 적용 예:
--   mysql --default-character-set=utf8mb4 -h <호스트> -u <사용자> -p <DB 이름> < db/manual/009_add_restaurant_kakao_place_id.sql
-- =====================================================================

SET NAMES utf8mb4;

ALTER TABLE restaurant
    ADD COLUMN kakao_place_id VARCHAR(20) NULL AFTER longitude,
    ADD CONSTRAINT uk_restaurant_kakao_place UNIQUE (kakao_place_id);
