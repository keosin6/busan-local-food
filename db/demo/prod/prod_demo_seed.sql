-- =====================================================================
-- 운영 DB 전용 시연 데이터 (db/demo/local_demo_data.sql의 운영판). 실제 이용자 데이터가 아니다.
--
-- 담는 것 (모두 표시가 있다):
--   - 시연 회원 7명. 닉네임은 '시연회원NN', 이메일은 예약 도메인 demo.invalid.
--     비밀번호 로그인이 불가능하다 (password_hash는 NULL, google_sub는 시연 전용 값). 공개된 공통 비밀번호는 없다.
--   - 실존하지 않는 가상 가게 3곳. 이름 앞에 '[시연] '을 붙이고 소개에 [시연용 가상 가게]를 넣는다.
--   - 가상 가게 3곳의 리뷰 13개. 내용 앞에 '[시연 리뷰] '를 붙인다.
--   - 찜 6개 (시연 회원 → 가상 가게).
--
-- 담지 않는 것:
--   - 실존 맛집 128곳에 대한 리뷰·평점·찜 (SQL 010 맛집에는 시연 데이터가 들어가지 않는다).
--   - 관리자 계정. 작성자는 기존 ADMIN 회원이다. ADMIN이 없으면 아무 행도 들어가지 않는다.
--   - 사진 메타데이터와 삭제 대기 작업 (S3에 없는 객체 키를 만들지 않는다).
--   - 고객센터 문의 (구현된 문의 테이블이 없다).
--   - AI 리뷰 요약 행. 요약은 서비스가 리뷰를 읽어 만들며, 시연용 문장을 직접 넣지 않는다 (아래 '요약' 참고).
--
-- 실행 조건: 세션 변수 @hankki_prod_demo = 1 이어야 행이 들어간다. 변수가 없으면 아무것도 하지 않는다.
-- 선행 조건: SQL 001~010 적용 완료, ADMIN 회원 1명 이상.
-- 재실행: 안전하다. 같은 이메일·가게·리뷰·찜이 있으면 건너뛴다.
-- 되돌리기: '[시연]' 가게와 demo-member 회원을 지운다 (리뷰·찜은 FK로 함께 지워진다). 다른 데이터는 건드리지 않는다.
-- =====================================================================

SET NAMES utf8mb4;
SET @hankki_prod_demo = IFNULL(@hankki_prod_demo, 0);


-- 시연 회원 (비밀번호 로그인 불가)
INSERT INTO member (email, password_hash, google_sub, nickname, role)
SELECT 'demo-member01@demo.invalid', NULL, 'demo-seed-member-01', '시연회원01', 'USER' FROM DUAL
WHERE @hankki_prod_demo = 1 AND EXISTS (SELECT 1 FROM member WHERE role = 'ADMIN')
  AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo-member01@demo.invalid' OR nickname = '시연회원01' OR google_sub = 'demo-seed-member-01');
INSERT INTO member (email, password_hash, google_sub, nickname, role)
SELECT 'demo-member02@demo.invalid', NULL, 'demo-seed-member-02', '시연회원02', 'USER' FROM DUAL
WHERE @hankki_prod_demo = 1 AND EXISTS (SELECT 1 FROM member WHERE role = 'ADMIN')
  AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo-member02@demo.invalid' OR nickname = '시연회원02' OR google_sub = 'demo-seed-member-02');
INSERT INTO member (email, password_hash, google_sub, nickname, role)
SELECT 'demo-member03@demo.invalid', NULL, 'demo-seed-member-03', '시연회원03', 'USER' FROM DUAL
WHERE @hankki_prod_demo = 1 AND EXISTS (SELECT 1 FROM member WHERE role = 'ADMIN')
  AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo-member03@demo.invalid' OR nickname = '시연회원03' OR google_sub = 'demo-seed-member-03');
INSERT INTO member (email, password_hash, google_sub, nickname, role)
SELECT 'demo-member04@demo.invalid', NULL, 'demo-seed-member-04', '시연회원04', 'USER' FROM DUAL
WHERE @hankki_prod_demo = 1 AND EXISTS (SELECT 1 FROM member WHERE role = 'ADMIN')
  AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo-member04@demo.invalid' OR nickname = '시연회원04' OR google_sub = 'demo-seed-member-04');
INSERT INTO member (email, password_hash, google_sub, nickname, role)
SELECT 'demo-member05@demo.invalid', NULL, 'demo-seed-member-05', '시연회원05', 'USER' FROM DUAL
WHERE @hankki_prod_demo = 1 AND EXISTS (SELECT 1 FROM member WHERE role = 'ADMIN')
  AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo-member05@demo.invalid' OR nickname = '시연회원05' OR google_sub = 'demo-seed-member-05');
INSERT INTO member (email, password_hash, google_sub, nickname, role)
SELECT 'demo-member06@demo.invalid', NULL, 'demo-seed-member-06', '시연회원06', 'USER' FROM DUAL
WHERE @hankki_prod_demo = 1 AND EXISTS (SELECT 1 FROM member WHERE role = 'ADMIN')
  AND NOT EXISTS (SELECT 1 FROM member WHERE email = 'demo-member06@demo.invalid' OR nickname = '시연회원06' OR google_sub = 'demo-seed-member-06');

-- 가상 가게 (실존하지 않음, 작성자는 기존 ADMIN 중 가장 먼저 가입한 회원)
INSERT INTO restaurant (member_id, category_id, name, address, phone, description)
SELECT m.id, c.id, '[시연] 온새미국수', '부산 수영구 한끼로 7', NULL, '[시연용 가상 가게] 멸치 육수로 말아 내는 잔치국수와 새콤한 비빔국수를 파는 작은 국숫집입니다.'
FROM (SELECT id FROM member WHERE role = 'ADMIN' ORDER BY id LIMIT 1) m JOIN category c ON c.name = '한식'
WHERE @hankki_prod_demo = 1
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '[시연] 온새미국수' AND r.address = '부산 수영구 한끼로 7');
INSERT INTO restaurant (member_id, category_id, name, address, phone, description)
SELECT m.id, c.id, '[시연] 바다곁 생선구이', '부산 해운대구 모래톱길 12', NULL, '[시연용 가상 가게] 고등어, 갈치 같은 생선을 구워 한 상 차림으로 내는 식당입니다.'
FROM (SELECT id FROM member WHERE role = 'ADMIN' ORDER BY id LIMIT 1) m JOIN category c ON c.name = '해산물'
WHERE @hankki_prod_demo = 1
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '[시연] 바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12');
INSERT INTO restaurant (member_id, category_id, name, address, phone, description)
SELECT m.id, c.id, '[시연] 모래톱커피', '부산 중구 물결로 3', NULL, '[시연용 가상 가게] 직접 볶은 원두로 커피를 내리고, 스콘과 구움과자를 굽는 카페입니다.'
FROM (SELECT id FROM member WHERE role = 'ADMIN' ORDER BY id LIMIT 1) m JOIN category c ON c.name = '카페·디저트'
WHERE @hankki_prod_demo = 1
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '[시연] 모래톱커피' AND r.address = '부산 중구 물결로 3');

-- 리뷰 13개 (가상 가게에만). 내용 앞에 [시연 리뷰]를 붙인다.
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 5, '[시연 리뷰] 멸치 육수가 진하게 우러나서 첫 숟가락부터 좋았어요. 비빔국수는 새콤달콤한 편이라 잔치국수랑 하나씩 시켜서 나눠 먹으니 딱이었습니다. 점심시간엔 줄이 조금 있어요.', NOW(6) - INTERVAL 21 DAY, NOW(6) - INTERVAL 21 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member01@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '[시연 리뷰] 바다 산책하고 들렀는데 가격이 착해서 부담이 없었어요. 김치가 직접 담근 맛이라 국수랑 잘 어울림. 다만 자리가 좁아서 넷이 가긴 애매합니다.', NOW(6) - INTERVAL 15 DAY, NOW(6) - INTERVAL 15 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member02@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '[시연 리뷰] 평일 저녁 혼밥. 면이 퍼지기 전에 빨리 드시는 걸 추천합니다 ㅎㅎ 육수 더 필요하냐고 먼저 물어봐 주셔서 기분 좋게 먹고 나왔어요.', NOW(6) - INTERVAL 9 DAY, NOW(6) - INTERVAL 9 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member04@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 3, '[시연 리뷰] 개인적으로는 간이 조금 심심했어요. 테이블에 있는 양념장을 넣으니 괜찮아졌고, 다음엔 비빔으로 먹어 볼 생각입니다.', NOW(6) - INTERVAL 6 DAY, NOW(6) - INTERVAL 6 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member03@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 5, '[시연 리뷰] 아이랑 같이 갔는데 덜 맵게 해 주셔서 좋았어요. 주차는 근처 공영주차장을 이용했습니다.', NOW(6) - INTERVAL 2 DAY, NOW(6) - INTERVAL 2 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member05@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 온새미국수' AND r.address = '부산 수영구 한끼로 7'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 5, '[시연 리뷰] 고등어랑 갈치가 같이 나오는 모둠구이를 먹었어요. 겉은 바삭하고 속은 촉촉. 반찬 가짓수가 많은데 다 정갈해서 밥 한 공기 추가했습니다.', NOW(6) - INTERVAL 18 DAY, NOW(6) - INTERVAL 18 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member06@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '[시연 리뷰] 회사 동료들이랑 점심 회식으로 방문. 예약하고 가서 기다리지 않았어요. 생선 굽는 데 시간이 좀 걸리니 여유 있을 때 가세요.', NOW(6) - INTERVAL 12 DAY, NOW(6) - INTERVAL 12 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member01@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '[시연 리뷰] 부모님 모시고 가기 좋은 곳. 1인당 만오천 원 안팎이었던 걸로 기억합니다. 같이 나온 된장찌개가 의외로 맛있었어요.', NOW(6) - INTERVAL 7 DAY, NOW(6) - INTERVAL 7 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member04@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 2, '[시연 리뷰] 주말 점심이라 그런지 너무 붐볐고 생선이 조금 짜게 느껴졌어요. 평일에 한 번 더 가 보고 생각을 정리해 볼게요.', NOW(6) - INTERVAL 3 DAY, NOW(6) - INTERVAL 3 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member02@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 바다곁 생선구이' AND r.address = '부산 해운대구 모래톱길 12'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 5, '[시연 리뷰] 무화과 스콘이 정말 맛있었어요! 버터 향이 진하고 겉이 바삭해요. 오후 3시쯤 가니 스콘이 거의 다 팔리고 없더라고요.', NOW(6) - INTERVAL 14 DAY, NOW(6) - INTERVAL 14 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member05@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 모래톱커피' AND r.address = '부산 중구 물결로 3'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '[시연 리뷰] 산미 있는 원두를 좋아하면 추천. 창가 자리가 넓어서 노트북 작업하기 편했습니다. 콘센트는 벽 쪽 자리에만 있어요.', NOW(6) - INTERVAL 10 DAY, NOW(6) - INTERVAL 10 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member03@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 모래톱커피' AND r.address = '부산 중구 물결로 3'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 4, '[시연 리뷰] 남포동 구경하다 쉬어 가기 좋은 곳. 라떼가 고소하고 양도 넉넉한 편. 음악 소리가 조금 큰 건 호불호가 있을 듯.', NOW(6) - INTERVAL 5 DAY, NOW(6) - INTERVAL 5 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member06@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 모래톱커피' AND r.address = '부산 중구 물결로 3'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);
INSERT INTO review (restaurant_id, member_id, rating, content, created_at, updated_at)
SELECT r.id, m.id, 3, '[시연 리뷰] 커피는 무난했는데 디저트 가격이 좀 있는 편이에요. 분위기는 조용하고 깔끔해서 대화하기엔 좋았습니다.', NOW(6) - INTERVAL 1 DAY, NOW(6) - INTERVAL 1 DAY
FROM restaurant r JOIN member m ON m.email = 'demo-member01@demo.invalid'
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 모래톱커피' AND r.address = '부산 중구 물결로 3'
  AND NOT EXISTS (SELECT 1 FROM review v WHERE v.restaurant_id = r.id AND v.member_id = m.id);

-- 평균 평점과 리뷰 수를 리뷰 행으로 다시 계산한다 (가상 가게 3곳만. 서비스 계산 규칙: 소수 첫째 자리 반올림).
UPDATE restaurant r
SET r.review_count = (SELECT COUNT(*) FROM review v WHERE v.restaurant_id = r.id),
    r.average_rating = COALESCE((SELECT ROUND(AVG(v.rating), 1) FROM review v WHERE v.restaurant_id = r.id), 0.0)
WHERE @hankki_prod_demo = 1 AND r.name IN ('[시연] 온새미국수', '[시연] 바다곁 생선구이', '[시연] 모래톱커피');

-- 찜 6개 (시연 회원 → 가상 가게)
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '[시연] 온새미국수'
WHERE @hankki_prod_demo = 1 AND m.email = 'demo-member01@demo.invalid'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '[시연] 온새미국수'
WHERE @hankki_prod_demo = 1 AND m.email = 'demo-member02@demo.invalid'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '[시연] 모래톱커피'
WHERE @hankki_prod_demo = 1 AND m.email = 'demo-member05@demo.invalid'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '[시연] 바다곁 생선구이'
WHERE @hankki_prod_demo = 1 AND m.email = 'demo-member06@demo.invalid'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '[시연] 모래톱커피'
WHERE @hankki_prod_demo = 1 AND m.email = 'demo-member03@demo.invalid'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
INSERT INTO favorite (member_id, restaurant_id)
SELECT m.id, r.id FROM member m JOIN restaurant r ON r.name = '[시연] 바다곁 생선구이'
WHERE @hankki_prod_demo = 1 AND m.email = 'demo-member04@demo.invalid'
  AND NOT EXISTS (SELECT 1 FROM favorite f WHERE f.member_id = m.id AND f.restaurant_id = r.id);
-- AI 리뷰 요약 시연 (리뷰 3개 이상인 가상 가게 3곳).
-- 요약 문장은 시연 리뷰 내용만 옮긴 예시이며, 앞에 [시연용 예시 요약]을 붙여 실제 AI 생성 결과와 구분한다.
-- source_review_count는 현재 리뷰 수를 그대로 쓰므로 서비스가 이 요약을 최신 캐시로 보여 준다.
INSERT INTO ai_review_summary (restaurant_id, summary, source_review_count)
SELECT r.id, '[시연용 예시 요약] 멸치 육수가 진하고 가격이 부담 없다는 평이 많습니다. 비빔국수는 새콤달콤하고, 점심에는 줄이 있으며 자리가 좁다는 의견도 있습니다. 간이 심심했다는 리뷰도 있습니다.',
       (SELECT COUNT(*) FROM review v WHERE v.restaurant_id = r.id)
FROM restaurant r
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 온새미국수'
  AND (SELECT COUNT(*) FROM review v WHERE v.restaurant_id = r.id) >= 3
  AND NOT EXISTS (SELECT 1 FROM ai_review_summary s WHERE s.restaurant_id = r.id);
INSERT INTO ai_review_summary (restaurant_id, summary, source_review_count)
SELECT r.id, '[시연용 예시 요약] 구운 생선이 바삭하고 반찬이 정갈하다는 평이 있습니다. 주말 점심에는 붐비고 생선이 짜게 느껴졌다는 의견이 있어, 여유 있는 평일 방문을 권하는 리뷰도 있습니다.',
       (SELECT COUNT(*) FROM review v WHERE v.restaurant_id = r.id)
FROM restaurant r
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 바다곁 생선구이'
  AND (SELECT COUNT(*) FROM review v WHERE v.restaurant_id = r.id) >= 3
  AND NOT EXISTS (SELECT 1 FROM ai_review_summary s WHERE s.restaurant_id = r.id);
INSERT INTO ai_review_summary (restaurant_id, summary, source_review_count)
SELECT r.id, '[시연용 예시 요약] 무화과 스콘과 라떼가 맛있다는 평이 있고, 창가 자리가 넓어 작업하기 편하다는 의견이 많습니다. 디저트 가격이 다소 높고 음악 소리가 크다는 의견도 있습니다.',
       (SELECT COUNT(*) FROM review v WHERE v.restaurant_id = r.id)
FROM restaurant r
WHERE @hankki_prod_demo = 1 AND r.name = '[시연] 모래톱커피'
  AND (SELECT COUNT(*) FROM review v WHERE v.restaurant_id = r.id) >= 3
  AND NOT EXISTS (SELECT 1 FROM ai_review_summary s WHERE s.restaurant_id = r.id);
