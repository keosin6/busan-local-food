-- =====================================================================
-- 로컬·테스트 DB 전용 시연 데이터. 운영 DB에서 실행하지 않는다.
--
-- 담는 것:
--   - 시연용 회원 7명 (관리자 1명 포함). 이메일은 예약 도메인 example.com이고 비밀번호는 모두 hankki-demo-2026이다.
--   - 실존하지 않는 가상의 가게 3곳. 가게 이름과 도로명은 카카오 장소·주소 검색에 결과가 없는 것으로 골랐고, 좌표는 넣지 않는다.
--   - 가상 가게 3곳에만 리뷰 13개와 찜 6개. 실제 가게(SQL 010)에는 리뷰·찜을 넣지 않는다.
--   리뷰는 AI 리뷰 요약(리뷰 3개 이상), 평점, 찜, 관리자 화면을 로컬에서 시연하기 위한 것이다.
--
-- 실수로 운영 DB에 실행되지 않도록, 세션 변수를 켜야만 행이 들어간다. 변수가 없으면 아무 행도 들어가지 않는다.
-- 실행 순서 (로컬): 001~009 → 이 파일 → 010. 이 파일이 만든 관리자가 010 맛집의 작성자가 된다.
--   mysql --default-character-set=utf8mb4 -u <사용자> -p <로컬 DB 이름> \
--     -e "SET @hankki_local_demo = 1; source db/demo/local_demo_data.sql;"
-- 재실행: 안전하다. 같은 이메일·가게·리뷰·찜이 있으면 건너뛴다.
-- 지우기: 아래 가게 이름과 example.com 회원을 지우면 된다 (리뷰·찜은 FK로 함께 지워지거나 먼저 지운다).
-- =====================================================================

SET NAMES utf8mb4;
SET @hankki_local_demo = IFNULL(@hankki_local_demo, 0);

-- 회원
INSERT INTO member (email, password_hash, nickname, role)
SELECT 'admin@example.com', '$2a$10$00k3izHWSqKLGIdMXTF/EuNEPFQMZzVq4qzTduyZ1BF6gmqDQhTp.', '운영자', 'ADMIN' FROM DUAL
WHERE @hankki_local_demo = 1 AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'admin@example.com' OR nickname = '운영자');
INSERT INTO member (email, password_hash, nickname, role)
SELECT 'demo1@example.com', '$2a$10$00k3izHWSqKLGIdMXTF/EuNEPFQMZzVq4qzTduyZ1BF6gmqDQhTp.', '국밥탐험가', 'USER' FROM DUAL
WHERE @hankki_local_demo = 1 AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo1@example.com' OR nickname = '국밥탐험가');
INSERT INTO member (email, password_hash, nickname, role)
SELECT 'demo2@example.com', '$2a$10$00k3izHWSqKLGIdMXTF/EuNEPFQMZzVq4qzTduyZ1BF6gmqDQhTp.', '광안리산책', 'USER' FROM DUAL
WHERE @hankki_local_demo = 1 AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo2@example.com' OR nickname = '광안리산책');
INSERT INTO member (email, password_hash, nickname, role)
SELECT 'demo3@example.com', '$2a$10$00k3izHWSqKLGIdMXTF/EuNEPFQMZzVq4qzTduyZ1BF6gmqDQhTp.', '밀면러버', 'USER' FROM DUAL
WHERE @hankki_local_demo = 1 AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo3@example.com' OR nickname = '밀면러버');
INSERT INTO member (email, password_hash, nickname, role)
SELECT 'demo4@example.com', '$2a$10$00k3izHWSqKLGIdMXTF/EuNEPFQMZzVq4qzTduyZ1BF6gmqDQhTp.', '주말미식가', 'USER' FROM DUAL
WHERE @hankki_local_demo = 1 AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo4@example.com' OR nickname = '주말미식가');
INSERT INTO member (email, password_hash, nickname, role)
SELECT 'demo5@example.com', '$2a$10$00k3izHWSqKLGIdMXTF/EuNEPFQMZzVq4qzTduyZ1BF6gmqDQhTp.', '빵순이부산', 'USER' FROM DUAL
WHERE @hankki_local_demo = 1 AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo5@example.com' OR nickname = '빵순이부산');
INSERT INTO member (email, password_hash, nickname, role)
SELECT 'demo6@example.com', '$2a$10$00k3izHWSqKLGIdMXTF/EuNEPFQMZzVq4qzTduyZ1BF6gmqDQhTp.', '바다보며한잔', 'USER' FROM DUAL
WHERE @hankki_local_demo = 1 AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo6@example.com' OR nickname = '바다보며한잔');

-- 가상 가게 (실존하지 않음)
INSERT INTO restaurant (member_id, category_id, name, address, phone, description)
SELECT m.id, c.id, '온새미국수', '부산 수영구 한끼로 7', NULL, '멸치 육수로 말아 내는 잔치국수와 새콤한 비빔국수를 파는 작은 국숫집입니다.'
FROM member m JOIN category c ON c.name = '한식'
WHERE @hankki_local_demo = 1 AND m.email = 'admin@example.com'
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '온새미국수' AND r.address = '부산 수영구 한끼로 7');
INSERT INTO restaurant (member_id, category_id, name, address, phone, description)
SELECT m.id, c.id, '바다곁 생선구이', '부산 해운대구 모래톱길 12', NULL, '고등어, 갈치 같은 생선을 구워 한 상 차림으로 내는 식당입니다.'
FROM member m JOIN category c ON c.name = '해산물'
WHERE @hankki_local_demo = 1 AND m.email = 'admin@example.com'
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12');
INSERT INTO restaurant (member_id, category_id, name, address, phone, description)
SELECT m.id, c.id, '모래톱커피', '부산 중구 물결로 3', NULL, '직접 볶은 원두로 커피를 내리고, 스콘과 구움과자를 굽는 카페입니다.'
FROM member m JOIN category c ON c.name = '카페·디저트'
WHERE @hankki_local_demo = 1 AND m.email = 'admin@example.com'
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '모래톱커피' AND r.address = '부산 중구 물결로 3');

-- 리뷰 (가상 가게에만)
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 5, '멸치 육수가 진하게 우러나서 첫 숟가락부터 좋았어요. 비빔국수는 새콤달콤한 편이라 잔치국수랑 하나씩 시켜서 나눠 먹으니 딱이었습니다. 점심시간엔 줄이 조금 있어요.', NOW(6) - INTERVAL 21 DAY, NOW(6) - INTERVAL 21 DAY
FROM restaurant r JOIN member m ON m.email = 'demo1@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '바다 산책하고 들렀는데 가격이 착해서 부담이 없었어요. 김치가 직접 담근 맛이라 국수랑 잘 어울림. 다만 자리가 좁아서 넷이 가긴 애매합니다.', NOW(6) - INTERVAL 15 DAY, NOW(6) - INTERVAL 15 DAY
FROM restaurant r JOIN member m ON m.email = 'demo2@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '평일 저녁 혼밥. 면이 퍼지기 전에 빨리 드시는 걸 추천합니다 ㅎㅎ 육수 더 필요하냐고 먼저 물어봐 주셔서 기분 좋게 먹고 나왔어요.', NOW(6) - INTERVAL 9 DAY, NOW(6) - INTERVAL 9 DAY
FROM restaurant r JOIN member m ON m.email = 'demo4@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 3, '개인적으로는 간이 조금 심심했어요. 테이블에 있는 양념장을 넣으니 괜찮아졌고, 다음엔 비빔으로 먹어 볼 생각입니다.', NOW(6) - INTERVAL 6 DAY, NOW(6) - INTERVAL 6 DAY
FROM restaurant r JOIN member m ON m.email = 'demo3@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 5, '아이랑 같이 갔는데 덜 맵게 해 주셔서 좋았어요. 주차는 근처 공영주차장을 이용했습니다.', NOW(6) - INTERVAL 2 DAY, NOW(6) - INTERVAL 2 DAY
FROM restaurant r JOIN member m ON m.email = 'demo5@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 5, '고등어랑 갈치가 같이 나오는 모둠구이를 먹었어요. 겉은 바삭하고 속은 촉촉. 반찬 가짓수가 많은데 다 정갈해서 밥 한 공기 추가했습니다.', NOW(6) - INTERVAL 18 DAY, NOW(6) - INTERVAL 18 DAY
FROM restaurant r JOIN member m ON m.email = 'demo6@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '회사 동료들이랑 점심 회식으로 방문. 예약하고 가서 기다리지 않았어요. 생선 굽는 데 시간이 좀 걸리니 여유 있을 때 가세요.', NOW(6) - INTERVAL 12 DAY, NOW(6) - INTERVAL 12 DAY
FROM restaurant r JOIN member m ON m.email = 'demo1@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '부모님 모시고 가기 좋은 곳. 1인당 만오천 원 안팎이었던 걸로 기억합니다. 같이 나온 된장찌개가 의외로 맛있었어요.', NOW(6) - INTERVAL 7 DAY, NOW(6) - INTERVAL 7 DAY
FROM restaurant r JOIN member m ON m.email = 'demo4@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 2, '주말 점심이라 그런지 너무 붐볐고 생선이 조금 짜게 느껴졌어요. 평일에 한 번 더 가 보고 생각을 정리해 볼게요.', NOW(6) - INTERVAL 3 DAY, NOW(6) - INTERVAL 3 DAY
FROM restaurant r JOIN member m ON m.email = 'demo2@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 5, '무화과 스콘이 정말 맛있었어요! 버터 향이 진하고 겉이 바삭해요. 오후 3시쯤 가니 스콘이 거의 다 팔리고 없더라고요.', NOW(6) - INTERVAL 14 DAY, NOW(6) - INTERVAL 14 DAY
FROM restaurant r JOIN member m ON m.email = 'demo5@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '모래톱커피' AND r.address = '부산 중구 물결로 3'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '산미 있는 원두를 좋아하면 추천. 창가 자리가 넓어서 노트북 작업하기 편했습니다. 콘센트는 벽 쪽 자리에만 있어요.', NOW(6) - INTERVAL 10 DAY, NOW(6) - INTERVAL 10 DAY
FROM restaurant r JOIN member m ON m.email = 'demo3@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '모래톱커피' AND r.address = '부산 중구 물결로 3'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '남포동 구경하다 쉬어 가기 좋은 곳. 라떼가 고소하고 양도 넉넉한 편. 음악 소리가 조금 큰 건 호불호가 있을 듯.', NOW(6) - INTERVAL 5 DAY, NOW(6) - INTERVAL 5 DAY
FROM restaurant r JOIN member m ON m.email = 'demo6@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '모래톱커피' AND r.address = '부산 중구 물결로 3'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 3, '커피는 무난했는데 디저트 가격이 좀 있는 편이에요. 분위기는 조용하고 깔끔해서 대화하기엔 좋았습니다.', NOW(6) - INTERVAL 1 DAY, NOW(6) - INTERVAL 1 DAY
FROM restaurant r JOIN member m ON m.email = 'demo1@example.com'
WHERE @hankki_local_demo = 1 AND r.name = '모래톱커피' AND r.address = '부산 중구 물결로 3'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);

-- 평균 평점과 리뷰 수를 리뷰 행으로 다시 계산한다 (서비스의 계산 규칙과 같다: 소수 첫째 자리 반올림).
UPDATE restaurant r
SET r.review_count = (SELECT COUNT(*) FROM review v WHERE v.restaurant_id = r.id),
    r.average_rating = COALESCE((SELECT ROUND(AVG(v.rating), 1) FROM review v WHERE v.restaurant_id = r.id), 0.0)
WHERE @hankki_local_demo = 1 AND r.name IN ('온새미국수', '바다곁 생선구이', '모래톱커피');

-- 찜 (가상 가게에만)
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '온새미국수'
WHERE @hankki_local_demo = 1 AND m.email = 'demo1@example.com'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '온새미국수'
WHERE @hankki_local_demo = 1 AND m.email = 'demo2@example.com'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '모래톱커피'
WHERE @hankki_local_demo = 1 AND m.email = 'demo5@example.com'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '바다곁 생선구이'
WHERE @hankki_local_demo = 1 AND m.email = 'demo6@example.com'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '모래톱커피'
WHERE @hankki_local_demo = 1 AND m.email = 'demo3@example.com'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '바다곁 생선구이'
WHERE @hankki_local_demo = 1 AND m.email = 'demo4@example.com'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
