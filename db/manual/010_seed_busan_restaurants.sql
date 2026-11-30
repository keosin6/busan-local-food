-- =====================================================================
-- 010: 부산 맛집 초기 데이터 128곳 (F1-02 맛집). 카카오 로컬 키워드 검색 결과 기준.
--
-- 출처: 카카오 로컬 API (장소명, 도로명 주소, 지번 주소의 동·리, 전화번호, 좌표, 카카오 장소 ID, 카카오 분류).
--   카테고리는 카카오 분류를 이 서비스의 카테고리(004 시드 10개)에 맞췄다.
--   소개 문구는 지역(구·동), 카카오 분류, 가까운 지하철역과 직선거리만 쓴 문장이다. 대표 메뉴·가격·영업시간·사진·리뷰·평점은 확인할 수 없어 넣지 않았다.
--   지하철역은 카카오 카테고리 검색(SW8, 기준 좌표는 맛집 좌표, 거리순 1곳)으로 구했다. 직선거리이며 도보 거리나 소요 시간이 아니다.
--   카카오 분류와 지역·음식 태그는 src/main/resources/content/restaurant-places.json에 카카오 장소 ID로 따로 둔다.
--   16개 구·군에서 음식 종류(한식·해산물·고기·구이·일식·중식·분식·카페·디저트·양식)별로 한 곳씩 골랐다.
--   카카오 API로는 폐업 여부를 확인할 수 없다. 상세 화면의 카카오맵 링크에서 최신 정보를 확인한다.
--
-- 적용 전 확인:
--   1) 001~009가 적용되어 있어야 한다 (restaurant.kakao_place_id, category 시드 10개).
--   2) 작성자(member_id)는 ADMIN 회원, 없으면 가장 먼저 가입한 회원이다. 회원이 한 명도 없으면 아무 행도 들어가지 않는다.
--
-- 중복 방지와 재실행:
--   같은 kakao_place_id가 있거나, 이름과 주소가 모두 같은 맛집이 이미 있으면 그 행은 건너뛴다.
--   여러 번 실행해도 행이 늘지 않는다. 기존 맛집·회원·리뷰는 수정하거나 지우지 않는다.
--   중간에 실패하면 이미 들어간 행은 그대로 두고, 원인을 고친 뒤 이 파일을 다시 실행하면 남은 행만 들어간다.
--
-- 적용 예 (값은 실행하는 사람이 직접 입력):
--   mysql --default-character-set=utf8mb4 -h <호스트> -u <사용자> -p <DB 이름> < db/manual/010_seed_busan_restaurants.sql
-- 적용 후 확인: SELECT COUNT(*) FROM restaurant WHERE kakao_place_id IS NOT NULL;
-- =====================================================================

SET NAMES utf8mb4;

-- 해운대구 · 한식 · 카카오 16722795
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '해운대밀면', '부산 해운대구 중동2로10번길 21', '051-743-0392',
       '해운대구 중동에 자리한 국숫집입니다. 가장 가까운 지하철역은 중동역(부산2호선)이고, 직선거리는 약 470m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1633627, 129.1655879, '16722795'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '16722795')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '해운대밀면' AND r.address = '부산 해운대구 중동2로10번길 21');

-- 수영구 · 해산물 · 카카오 11002178
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '대영횟집', '부산 수영구 광안해변로344번길 17-20 (민락동)', '051-759-9002',
       '수영구 민락동에서 찾을 수 있는 횟집입니다. 가장 가까운 지하철역은 센텀시티역(부산2호선)이고, 직선거리는 약 1.5km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1550408, 129.1316512, '11002178'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '11002178')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '대영횟집' AND r.address = '부산 수영구 광안해변로344번길 17-20 (민락동)');

-- 부산진구 · 고기·구이 · 카카오 11913255
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '세연정 가야점', '부산 부산진구 가야대로 554 (가야동)', '051-867-2000',
       '부산진구 가야동에 자리한 고깃집입니다. 가장 가까운 지하철역은 동의대역(부산2호선)이고, 직선거리는 약 50m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1536232, 129.0326913, '11913255'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '11913255')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '세연정 가야점' AND r.address = '부산 부산진구 가야대로 554 (가야동)');

-- 중구 · 일식 · 카카오 8532756
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '중앙모밀', '부산 중구 중앙대로49번길 9-1 (중앙동2가)', '051-246-8686',
       '중구 중앙동2가 동네의 돈가스·우동집입니다. 가장 가까운 지하철역은 중앙역(부산1호선)이고, 직선거리는 약 230m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1018563, 129.0352692, '8532756'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8532756')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '중앙모밀' AND r.address = '부산 중구 중앙대로49번길 9-1 (중앙동2가)');

-- 동구 · 중식 · 카카오 8055877
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '일품향', '부산 동구 대영로243번길 22 (초량동)', '051-467-1016',
       '동구 초량동에 자리한 중식당입니다. 가장 가까운 지하철역은 부산역(부산1호선)이고, 직선거리는 약 220m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1131305, 129.0377079, '8055877'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8055877')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '일품향' AND r.address = '부산 동구 대영로243번길 22 (초량동)');

-- 동래구 · 분식 · 카카오 1350070025
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '금강만두 직영점', '부산 동래구 사직북로5번길 11 (사직동)', '051-502-8784',
       '동래구 사직동 동네의 분식집입니다. 가장 가까운 지하철역은 사직역(부산3호선)이고, 직선거리는 약 530m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1960781, 129.0602458, '1350070025'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1350070025')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '금강만두 직영점' AND r.address = '부산 동래구 사직북로5번길 11 (사직동)');

-- 남구 · 카페·디저트 · 카카오 1690966111
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '베이커리카페 가원', '부산 남구 백운포로 14 (용호동)', NULL,
       '남구 용호동에 자리한 디저트 카페입니다. 가장 가까운 지하철역은 경성대.부경대역(부산2호선)이고, 직선거리는 약 3.6km입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1068420, 129.1113579, '1690966111'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1690966111')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '베이커리카페 가원' AND r.address = '부산 남구 백운포로 14 (용호동)');

-- 연제구 · 양식 · 카카오 21211730
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '마조레', '부산 연제구 거제시장로11번길 21 (거제동)', '051-852-9822',
       '연제구 거제동에서 찾을 수 있는 이탈리안 레스토랑입니다. 가장 가까운 지하철역은 거제해맞이역(동해선)이고, 직선거리는 약 290m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1799137, 129.0717268, '21211730'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '21211730')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '마조레' AND r.address = '부산 연제구 거제시장로11번길 21 (거제동)');

-- 금정구 · 한식 · 카카오 21537796
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '원조밀면', '부산 금정구 부산대학로64번길 112 (장전동)', '051-582-8254',
       '금정구 장전동에서 찾을 수 있는 국숫집입니다. 가장 가까운 지하철역은 장전역(부산1호선)이고, 직선거리는 약 290m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2363436, 129.0858012, '21537796'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '21537796')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '원조밀면' AND r.address = '부산 금정구 부산대학로64번길 112 (장전동)');

-- 사하구 · 해산물 · 카카오 21338641
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '어부홍씨물회 화덕생선구이', '부산 사하구 하신중앙로 30 (장림동)', '051-262-2080',
       '사하구 장림동 동네의 횟집입니다. 가장 가까운 지하철역은 장림역(부산1호선)이고, 직선거리는 약 1.1km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0816241, 128.9650859, '21338641'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '21338641')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '어부홍씨물회 화덕생선구이' AND r.address = '부산 사하구 하신중앙로 30 (장림동)');

-- 사상구 · 고기·구이 · 카카오 8285082
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '대궐안집', '부산 사상구 광장로 68 (괘법동)', '051-322-1223',
       '사상구 괘법동에서 찾을 수 있는 갈빗집입니다. 가장 가까운 지하철역은 사상역(부산2호선)이고, 직선거리는 약 110m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1617221, 128.9840556, '8285082'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8285082')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '대궐안집' AND r.address = '부산 사상구 광장로 68 (괘법동)');

-- 북구 · 일식 · 카카오 628261614
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '박용채의대박터진돈까스', '부산 북구 덕천로304번길 18 (만덕동)', '051-331-9405',
       '북구 만덕동 동네의 돈가스·우동집입니다. 가장 가까운 지하철역은 만덕역(부산3호선)이고, 직선거리는 약 480m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.2087109, 129.0369055, '628261614'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '628261614')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '박용채의대박터진돈까스' AND r.address = '부산 북구 덕천로304번길 18 (만덕동)');

-- 강서구 · 중식 · 카카오 9799644
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '수차이나레스토랑 1호점', '부산 강서구 낙동남로 335 (송정동)', '051-971-8877',
       '강서구 송정동에 자리한 중식당입니다. 가장 가까운 지하철역은 신평역(부산1호선)이고, 직선거리는 약 9.6km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1106554, 128.8565820, '9799644'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '9799644')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '수차이나레스토랑 1호점' AND r.address = '부산 강서구 낙동남로 335 (송정동)');

-- 기장군 · 분식 · 카카오 10969264
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '호찐빵 부산점', '부산 기장군 일광읍 일광로 121 (이천리)', '051-722-7025',
       '기장군 이천리에서 찾을 수 있는 분식집입니다. 가장 가까운 지하철역은 일광역(동해선)이고, 직선거리는 약 190m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.2665970, 129.2347590, '10969264'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '10969264')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '호찐빵 부산점' AND r.address = '부산 기장군 일광읍 일광로 121 (이천리)');

-- 영도구 · 카페·디저트 · 카카오 1815462061
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '모모스 영도 로스터리&커피바', '부산 영도구 봉래나루로 160 (봉래동2가)', '051-512-7036',
       '영도구 봉래동2가에서 찾을 수 있는 커피 전문점입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 740m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.0962337, 129.0425657, '1815462061'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1815462061')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '모모스 영도 로스터리&커피바' AND r.address = '부산 영도구 봉래나루로 160 (봉래동2가)');

-- 서구 · 양식 · 카카오 510385750
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '브런치송도&디에이블', '부산 서구 충무대로34번길 47 (암남동)', '051-231-9177',
       '서구 암남동에서 찾을 수 있는 이탈리안 레스토랑입니다. 가장 가까운 지하철역은 자갈치역(부산1호선)이고, 직선거리는 약 2.4km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.0765944, 129.0171644, '510385750'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '510385750')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '브런치송도&디에이블' AND r.address = '부산 서구 충무대로34번길 47 (암남동)');

-- 해운대구 · 해산물 · 카카오 16782673
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '선창횟집', '부산 해운대구 달맞이길62번길 67 (중동)', '051-747-7470',
       '해운대구 중동 동네의 횟집입니다. 가장 가까운 지하철역은 중동역(부산2호선)이고, 직선거리는 약 1.2km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1569358, 129.1738314, '16782673'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '16782673')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '선창횟집' AND r.address = '부산 해운대구 달맞이길62번길 67 (중동)');

-- 수영구 · 고기·구이 · 카카오 1619739571
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '고결', '부산 수영구 광안해변로255번길 50 (민락동)', '051-757-1667',
       '수영구 민락동 동네의 고깃집입니다. 가장 가까운 지하철역은 광안역(부산2호선)이고, 직선거리는 약 730m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1572407, 129.1210650, '1619739571'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1619739571')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '고결' AND r.address = '부산 수영구 광안해변로255번길 50 (민락동)');

-- 부산진구 · 일식 · 카카오 1925321572
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '경찰서옆초밥집', '부산 부산진구 부전로 92 (부전동)', '051-818-3189',
       '부산진구 부전동 동네의 초밥집입니다. 가장 가까운 지하철역은 서면역(부산2호선)이고, 직선거리는 약 320m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1582735, 129.0548915, '1925321572'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1925321572')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '경찰서옆초밥집' AND r.address = '부산 부산진구 부전로 92 (부전동)');

-- 중구 · 중식 · 카카오 11892204
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '옥생관', '부산 중구 대청로 66 (부평동1가)', '051-245-8890',
       '중구 부평동1가 동네의 중식당입니다. 가장 가까운 지하철역은 자갈치역(부산1호선)이고, 직선거리는 약 630m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1028270, 129.0270383, '11892204'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '11892204')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '옥생관' AND r.address = '부산 중구 대청로 66 (부평동1가)');

-- 동구 · 분식 · 카카오 10487284
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '선화당', '부산 동구 초량로 63 (초량동)', NULL,
       '동구 초량동에서 찾을 수 있는 분식집입니다. 가장 가까운 지하철역은 초량역(부산1호선)이고, 직선거리는 약 640m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1196890, 129.0356865, '10487284'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '10487284')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '선화당' AND r.address = '부산 동구 초량로 63 (초량동)');

-- 동래구 · 카페·디저트 · 카카오 1828170625
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '로띠포레스트', '부산 동래구 금강로131번길 28-12 (온천동)', '051-557-9996',
       '동래구 온천동에 자리한 카페입니다. 가장 가까운 지하철역은 온천장역(부산1호선)이고, 직선거리는 약 610m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2208718, 129.0797749, '1828170625'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1828170625')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '로띠포레스트' AND r.address = '부산 동래구 금강로131번길 28-12 (온천동)');

-- 남구 · 양식 · 카카오 628382970
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '해쉬', '부산 남구 수영로334번길 24 (대연동)', '010-7473-2546',
       '남구 대연동에 자리한 양식당입니다. 가장 가까운 지하철역은 경성대.부경대역(부산2호선)이고, 직선거리는 약 200m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1373373, 129.1026977, '628382970'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '628382970')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '해쉬' AND r.address = '부산 남구 수영로334번길 24 (대연동)');

-- 연제구 · 한식 · 카카오 25041331
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '국제밀면 본점', '부산 연제구 중앙대로1235번길 23-6 (거제동)', '051-501-5507',
       '연제구 거제동에서 찾을 수 있는 국숫집입니다. 가장 가까운 지하철역은 교대역(부산1호선)이고, 직선거리는 약 240m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1969654, 129.0778225, '25041331'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '25041331')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '국제밀면 본점' AND r.address = '부산 연제구 중앙대로1235번길 23-6 (거제동)');

-- 금정구 · 해산물 · 카카오 1132961229
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '한울타리 1호점', '부산 금정구 오시게로 16 (부곡동)', '051-333-9808',
       '금정구 부곡동 동네의 횟집입니다. 가장 가까운 지하철역은 온천장역(부산1호선)이고, 직선거리는 약 140m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.2190021, 129.0861512, '1132961229'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1132961229')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '한울타리 1호점' AND r.address = '부산 금정구 오시게로 16 (부곡동)');

-- 사하구 · 고기·구이 · 카카오 1956916825
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '돈미담왕소금구이 본점', '부산 사하구 하신번영로 378 (하단동)', '051-206-3339',
       '사하구 하단동에 자리한 고깃집입니다. 가장 가까운 지하철역은 하단역(부산1호선)이고, 직선거리는 약 1.1km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1145252, 128.9610458, '1956916825'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1956916825')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '돈미담왕소금구이 본점' AND r.address = '부산 사하구 하신번영로 378 (하단동)');

-- 사상구 · 일식 · 카카오 575569161
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '동백꽃초밥', '부산 사상구 사상로 232 (괘법동)', '010-8420-9197',
       '사상구 괘법동 동네의 초밥집입니다. 가장 가까운 지하철역은 사상역(부산2호선)이고, 직선거리는 약 360m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1657436, 128.9831459, '575569161'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '575569161')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '동백꽃초밥' AND r.address = '부산 사상구 사상로 232 (괘법동)');

-- 북구 · 중식 · 카카오 8792300
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '금용', '부산 북구 구포만세길 75 (구포동)', '0502-5552-4533',
       '북구 구포동에 자리한 중식당입니다. 가장 가까운 지하철역은 구포역(부산3호선)이고, 직선거리는 약 130m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.2054632, 128.9966623, '8792300'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8792300')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '금용' AND r.address = '부산 북구 구포만세길 75 (구포동)');

-- 강서구 · 분식 · 카카오 1010120566
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '명품달인김밥 녹산점', '부산 강서구 생곡로 14-1 (녹산동)', '051-941-0733',
       '강서구 녹산동에서 찾을 수 있는 분식집입니다. 가장 가까운 지하철역은 신평역(부산1호선)이고, 직선거리는 약 6.7km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1230021, 128.8956784, '1010120566'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1010120566')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '명품달인김밥 녹산점' AND r.address = '부산 강서구 생곡로 14-1 (녹산동)');

-- 기장군 · 카페·디저트 · 카카오 760104114
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '카페윤', '부산 기장군 기장읍 기장해안로 34-16 (시랑리)', '010-4944-0631',
       '기장군 시랑리에서 찾을 수 있는 카페입니다. 가장 가까운 지하철역은 송정역(동해선)이고, 직선거리는 약 1.1km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1818706, 129.2113307, '760104114'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '760104114')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '카페윤' AND r.address = '부산 기장군 기장읍 기장해안로 34-16 (시랑리)');

-- 영도구 · 양식 · 카카오 1297760860
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '그라치에', '부산 영도구 청학동로 12', '070-4150-9999',
       '영도구 청학동 동네의 양식당입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 2.6km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0890319, 129.0615508, '1297760860'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1297760860')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '그라치에' AND r.address = '부산 영도구 청학동로 12');

-- 서구 · 한식 · 카카오 9147677
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '송도제일밀면', '부산 서구 충무대로 8 (암남동)', '051-246-3144',
       '서구 암남동에서 찾을 수 있는 국숫집입니다. 가장 가까운 지하철역은 자갈치역(부산1호선)이고, 직선거리는 약 2.5km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0764166, 129.0164749, '9147677'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '9147677')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '송도제일밀면' AND r.address = '부산 서구 충무대로 8 (암남동)');

-- 해운대구 · 고기·구이 · 카카오 25038747
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '거대갈비', '부산 해운대구 달맞이길 22 (중동)', '010-8534-6658',
       '해운대구 중동에 자리한 갈빗집입니다. 가장 가까운 지하철역은 중동역(부산2호선)이고, 직선거리는 약 590m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1615561, 129.1669358, '25038747'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '25038747')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '거대갈비' AND r.address = '부산 해운대구 달맞이길 22 (중동)');

-- 수영구 · 일식 · 카카오 15206679
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '고옥', '부산 수영구 광남로 6 (남천동)', '051-622-1638',
       '수영구 남천동 동네의 일식집입니다. 가장 가까운 지하철역은 남천역(부산2호선)이고, 직선거리는 약 240m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1436194, 129.1096833, '15206679'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '15206679')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '고옥' AND r.address = '부산 수영구 광남로 6 (남천동)');

-- 부산진구 · 중식 · 카카오 25976846
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '홍유단', '부산 부산진구 부전로 34 (부전동)', '051-808-4001',
       '부산진구 부전동 동네의 중식당입니다. 가장 가까운 지하철역은 서면역(부산2호선)이고, 직선거리는 약 520m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1532153, 129.0564299, '25976846'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '25976846')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '홍유단' AND r.address = '부산 부산진구 부전로 34 (부전동)');

-- 중구 · 분식 · 카카오 7931954
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '18번완당집', '부산 중구 비프광장로 31 (남포동3가)', '051-245-0018',
       '중구 남포동3가에서 찾을 수 있는 분식집입니다. 가장 가까운 지하철역은 자갈치역(부산1호선)이고, 직선거리는 약 290m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0989424, 129.0284685, '7931954'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '7931954')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '18번완당집' AND r.address = '부산 중구 비프광장로 31 (남포동3가)');

-- 동구 · 카페·디저트 · 카카오 1540042655
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '딥커피스트릿', '부산 동구 중앙대로214번길 3-2 (초량동)', NULL,
       '동구 초량동 동네의 카페입니다. 가장 가까운 지하철역은 부산역(부산1호선)이고, 직선거리는 약 250m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1162657, 129.0411881, '1540042655'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1540042655')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '딥커피스트릿' AND r.address = '부산 동구 중앙대로214번길 3-2 (초량동)');

-- 동래구 · 양식 · 카카오 26576854
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '303화덕 동래점', '부산 동래구 차밭골로 37 (온천동)', '051-944-7044',
       '동래구 온천동 동네의 이탈리안 레스토랑입니다. 가장 가까운 지하철역은 명륜역(부산1호선)이고, 직선거리는 약 540m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2170910, 129.0774460, '26576854'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '26576854')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '303화덕 동래점' AND r.address = '부산 동래구 차밭골로 37 (온천동)');

-- 남구 · 한식 · 카카오 16697877
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '대연밀면', '부산 남구 천제등로 55 (대연동)', NULL,
       '남구 대연동에 자리한 국숫집입니다. 가장 가까운 지하철역은 대연역(부산2호선)이고, 직선거리는 약 470m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1313369, 129.0898102, '16697877'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '16697877')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '대연밀면' AND r.address = '부산 남구 천제등로 55 (대연동)');

-- 연제구 · 해산물 · 카카오 1537761036
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '한방장어구이 사직거제점', '부산 연제구 아시아드대로 8 (거제동)', '051-503-3353',
       '연제구 거제동 동네의 장어구이집입니다. 가장 가까운 지하철역은 거제역(부산3호선)이고, 직선거리는 약 400m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1861526, 129.0707623, '1537761036'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1537761036')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '한방장어구이 사직거제점' AND r.address = '부산 연제구 아시아드대로 8 (거제동)');

-- 금정구 · 고기·구이 · 카카오 15250444
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '부산갈매기', '부산 금정구 체육공원로 565 (두구동)', '051-508-6060',
       '금정구 두구동에서 찾을 수 있는 고깃집입니다. 가장 가까운 지하철역은 노포역(부산1호선)이고, 직선거리는 약 1.6km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2909389, 129.1104933, '15250444'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '15250444')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '부산갈매기' AND r.address = '부산 금정구 체육공원로 565 (두구동)');

-- 사하구 · 일식 · 카카오 25448231
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '늘솜', '부산 사하구 회화나무길 93 (괴정동)', '051-291-1647',
       '사하구 괴정동에 자리한 돈가스·우동집입니다. 가장 가까운 지하철역은 괴정역(부산1호선)이고, 직선거리는 약 160m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1012028, 128.9932615, '25448231'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '25448231')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '늘솜' AND r.address = '부산 사하구 회화나무길 93 (괴정동)');

-- 사상구 · 중식 · 카카오 8353680
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '상해만두 중화요리전문', '부산 사상구 대동로 73 (학장동)', '051-311-1151',
       '사상구 학장동에 자리한 중식당입니다. 가장 가까운 지하철역은 감전역(부산2호선)이고, 직선거리는 약 2.4km입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1372258, 128.9764749, '8353680'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8353680')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '상해만두 중화요리전문' AND r.address = '부산 사상구 대동로 73 (학장동)');

-- 북구 · 분식 · 카카오 21425664
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '맛나집', '부산 북구 덕천2길 47 (덕천동)', '051-333-7636',
       '북구 덕천동에서 찾을 수 있는 분식집입니다. 가장 가까운 지하철역은 덕천역(부산3호선)이고, 직선거리는 약 180m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2095914, 129.0078280, '21425664'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '21425664')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '맛나집' AND r.address = '부산 북구 덕천2길 47 (덕천동)');

-- 강서구 · 카페·디저트 · 카카오 951210066
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '오플로우', '부산 강서구 가락대로 1206 (봉림동)', '051-312-4074',
       '강서구 봉림동 동네의 카페입니다. 가장 가까운 지하철역은 공항역(부산김해경전철)이고, 직선거리는 약 4.3km입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1724955, 128.9010327, '951210066'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '951210066')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '오플로우' AND r.address = '부산 강서구 가락대로 1206 (봉림동)');

-- 기장군 · 양식 · 카카오 616819781
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '리버사이드', '부산 기장군 일광읍 일광로 582-44 (신평리)', '051-727-1855',
       '기장군 신평리에 자리한 이탈리안 레스토랑입니다. 가장 가까운 지하철역은 좌천역(동해선)이고, 직선거리는 약 2.5km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2929292, 129.2596352, '616819781'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '616819781')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '리버사이드' AND r.address = '부산 기장군 일광읍 일광로 582-44 (신평리)');

-- 영도구 · 한식 · 카카오 8914478
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '동방밀면', '부산 영도구 꿈나무길 239 (영선동2가)', '051-416-9592',
       '영도구 영선동2가에서 찾을 수 있는 국숫집입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 1.5km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.0866837, 129.0434392, '8914478'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8914478')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '동방밀면' AND r.address = '부산 영도구 꿈나무길 239 (영선동2가)');

-- 서구 · 해산물 · 카카오 21337418
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '선어마을', '부산 서구 구덕로114번길 17 (충무동1가)', '051-255-9668',
       '서구 충무동1가 동네의 횟집입니다. 가장 가까운 지하철역은 자갈치역(부산1호선)이고, 직선거리는 약 150m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.0971435, 129.0243844, '21337418'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '21337418')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '선어마을' AND r.address = '부산 서구 구덕로114번길 17 (충무동1가)');

-- 해운대구 · 일식 · 카카오 977177107
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '해목', '부산 해운대구 구남로24번길 8 (우동)', '0507-1385-3730',
       '해운대구 우동에 자리한 일식당입니다. 가장 가까운 지하철역은 해운대역(부산2호선)이고, 직선거리는 약 220m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1618140, 129.1596608, '977177107'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '977177107')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '해목' AND r.address = '부산 해운대구 구남로24번길 8 (우동)');

-- 수영구 · 중식 · 카카오 13608856
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '동방명주', '부산 수영구 남천바다로 31 (광안동)', '051-753-8885',
       '수영구 광안동 동네의 중식당입니다. 가장 가까운 지하철역은 금련산역(부산2호선)이고, 직선거리는 약 290m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1488045, 129.1139294, '13608856'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '13608856')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '동방명주' AND r.address = '부산 수영구 남천바다로 31 (광안동)');

-- 부산진구 · 분식 · 카카오 16222899
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '양가손만두', '부산 부산진구 가야대로482번길 16 (개금동)', '051-894-9870',
       '부산진구 개금동 동네의 분식집입니다. 가장 가까운 지하철역은 개금역(부산2호선)이고, 직선거리는 약 390m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1523087, 129.0246576, '16222899'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '16222899')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '양가손만두' AND r.address = '부산 부산진구 가야대로482번길 16 (개금동)');

-- 중구 · 카페·디저트 · 카카오 1230336841
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '아인스크레페', '부산 중구 광복로 69 (광복동2가)', NULL,
       '중구 광복동2가에서 찾을 수 있는 디저트 카페입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 230m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0990005, 129.0326378, '1230336841'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1230336841')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '아인스크레페' AND r.address = '부산 중구 광복로 69 (광복동2가)');

-- 동구 · 양식 · 카카오 472730548
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '고관함박', '부산 동구 중앙대로349번길 14 (수정동)', '051-911-8484',
       '동구 수정동에 자리한 스테이크·립 요리집입니다. 가장 가까운 지하철역은 부산진역(부산1호선)이고, 직선거리는 약 170m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1269417, 129.0462721, '472730548'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '472730548')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '고관함박' AND r.address = '부산 동구 중앙대로349번길 14 (수정동)');

-- 동래구 · 한식 · 카카오 11943082
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '쌍둥이돼지국밥', '부산 동래구 아시아드대로 147 (사직동)', '051-505-5075',
       '동래구 사직동에서 찾을 수 있는 국밥집입니다. 가장 가까운 지하철역은 사직역(부산3호선)이고, 직선거리는 약 120m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1975676, 129.0652215, '11943082'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '11943082')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '쌍둥이돼지국밥' AND r.address = '부산 동래구 아시아드대로 147 (사직동)');

-- 남구 · 해산물 · 카카오 8116757
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '김유순대구뽈찜전문점 별관', '부산 남구 진남로 15 (대연동)', '051-627-4319',
       '남구 대연동 동네의 생선·해물 요리집입니다. 가장 가까운 지하철역은 대연역(부산2호선)이고, 직선거리는 약 150m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1363540, 129.0915137, '8116757'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8116757')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '김유순대구뽈찜전문점 별관' AND r.address = '부산 남구 진남로 15 (대연동)');

-- 연제구 · 고기·구이 · 카카오 17039688
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '외식1번가 연제점', '부산 연제구 월드컵대로 201 (거제동)', '051-866-0866',
       '연제구 거제동에서 찾을 수 있는 갈빗집입니다. 가장 가까운 지하철역은 거제역(부산3호선)이고, 직선거리는 약 70m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1878993, 129.0743841, '17039688'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '17039688')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '외식1번가 연제점' AND r.address = '부산 연제구 월드컵대로 201 (거제동)');

-- 금정구 · 일식 · 카카오 704518356
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '톤쇼우 부산대본점', '부산 금정구 금강로 247-10 (장전동)', '010-5685-5482',
       '금정구 장전동에서 찾을 수 있는 돈가스·우동집입니다. 가장 가까운 지하철역은 부산대역(부산1호선)이고, 직선거리는 약 480m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2304476, 129.0842708, '704518356'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '704518356')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '톤쇼우 부산대본점' AND r.address = '부산 금정구 금강로 247-10 (장전동)');

-- 사하구 · 중식 · 카카오 1974809366
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '니하오', '부산 사하구 하신번영로201번길 20 (하단동)', '051-206-8787',
       '사하구 하단동 동네의 중식당입니다. 가장 가까운 지하철역은 신평역(부산1호선)이고, 직선거리는 약 540m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.0991968, 128.9571476, '1974809366'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1974809366')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '니하오' AND r.address = '부산 사하구 하신번영로201번길 20 (하단동)');

-- 사상구 · 분식 · 카카오 27504850
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '중국손만두', '부산 사상구 운산로 68 (괘법동)', '051-321-0045',
       '사상구 괘법동에 자리한 분식집입니다. 가장 가까운 지하철역은 사상역(부산2호선)이고, 직선거리는 약 500m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1671514, 128.9835730, '27504850'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '27504850')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '중국손만두' AND r.address = '부산 사상구 운산로 68 (괘법동)');

-- 북구 · 카페·디저트 · 카카오 864159092
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '카엘리움', '부산 북구 중리로 97 (만덕동)', '051-338-0102',
       '북구 만덕동 동네의 디저트 카페입니다. 가장 가까운 지하철역은 만덕역(부산3호선)이고, 직선거리는 약 820m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2138141, 129.0451894, '864159092'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '864159092')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '카엘리움' AND r.address = '부산 북구 중리로 97 (만덕동)');

-- 강서구 · 양식 · 카카오 1514387406
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '방코', '부산 강서구 새진목길 51 (명지동)', '051-271-2068',
       '강서구 명지동에 자리한 양식당입니다. 가장 가까운 지하철역은 신평역(부산1호선)이고, 직선거리는 약 4.2km입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1154460, 128.9222491, '1514387406'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1514387406')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '방코' AND r.address = '부산 강서구 새진목길 51 (명지동)');

-- 기장군 · 한식 · 카카오 885484405
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '오남매돼지국밥', '부산 기장군 정관읍 구연2로 6 (매학리)', '051-727-8288',
       '기장군 매학리에 자리한 국밥집입니다. 가장 가까운 지하철역은 좌천역(동해선)이고, 직선거리는 약 5.8km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.3211723, 129.1820684, '885484405'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '885484405')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '오남매돼지국밥' AND r.address = '부산 기장군 정관읍 구연2로 6 (매학리)');

-- 영도구 · 해산물 · 카카오 16218132
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '제주복국', '부산 영도구 절영로 481 (동삼동)', '051-405-5050',
       '영도구 동삼동 동네의 복어 요리집입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 4.3km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0709686, 129.0688591, '16218132'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '16218132')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '제주복국' AND r.address = '부산 영도구 절영로 481 (동삼동)');

-- 서구 · 고기·구이 · 카카오 776825053
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '부원냉삼집 송도해수욕장점', '부산 서구 등대로 9 (암남동)', '051-246-5757',
       '서구 암남동에 자리한 삼겹살집입니다. 가장 가까운 지하철역은 자갈치역(부산1호선)이고, 직선거리는 약 2.3km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0766030, 129.0241080, '776825053'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '776825053')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '부원냉삼집 송도해수욕장점' AND r.address = '부산 서구 등대로 9 (암남동)');

-- 해운대구 · 중식 · 카카오 11892127
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '신흥관', '부산 해운대구 중동1로 31-1', '051-746-0062',
       '해운대구 중동에서 찾을 수 있는 중식당입니다. 가장 가까운 지하철역은 해운대역(부산2호선)이고, 직선거리는 약 380m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1627090, 129.1629381, '11892127'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '11892127')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '신흥관' AND r.address = '부산 해운대구 중동1로 31-1');

-- 수영구 · 분식 · 카카오 8849564
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '다리집 본점', '부산 수영구 남천바다로10번길 70 (남천동)', NULL,
       '수영구 남천동에 자리한 떡볶이집입니다. 가장 가까운 지하철역은 금련산역(부산2호선)이고, 직선거리는 약 360m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1465001, 129.1106870, '8849564'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8849564')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '다리집 본점' AND r.address = '부산 수영구 남천바다로10번길 70 (남천동)');

-- 부산진구 · 카페·디저트 · 카카오 927453678
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '쉽커피', '부산 부산진구 서전로47번길 51 (전포동)', '070-4042-9377',
       '부산진구 전포동에 자리한 디저트 카페입니다. 가장 가까운 지하철역은 부전역(부산1호선)이고, 직선거리는 약 310m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1601979, 129.0646689, '927453678'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '927453678')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '쉽커피' AND r.address = '부산 부산진구 서전로47번길 51 (전포동)');

-- 중구 · 양식 · 카카오 1905426791
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '군스빽립', '부산 중구 광복중앙로 22-1 (광복동3가)', '010-2899-8965',
       '중구 광복동3가에 자리한 양식당입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 510m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1014215, 129.0311101, '1905426791'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1905426791')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '군스빽립' AND r.address = '부산 중구 광복중앙로 22-1 (광복동3가)');

-- 동구 · 한식 · 카카오 12478775
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '본전돼지국밥', '부산 동구 중앙대로214번길 3-8 (초량동)', '051-441-2946',
       '동구 초량동에 자리한 국밥집입니다. 가장 가까운 지하철역은 부산역(부산1호선)이고, 직선거리는 약 290m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1165795, 129.0413868, '12478775'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '12478775')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '본전돼지국밥' AND r.address = '부산 동구 중앙대로214번길 3-8 (초량동)');

-- 동래구 · 해산물 · 카카오 53689740
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '사랑수산 명륜온천본점', '부산 동래구 명륜로 144 (명륜동)', '051-556-2225',
       '동래구 명륜동에서 찾을 수 있는 횟집입니다. 가장 가까운 지하철역은 동래역(부산1호선)이고, 직선거리는 약 360m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.2066492, 129.0822250, '53689740'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '53689740')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '사랑수산 명륜온천본점' AND r.address = '부산 동래구 명륜로 144 (명륜동)');

-- 남구 · 고기·구이 · 카카오 26411049
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '꿈꾸는황소', '부산 남구 유엔평화로 21 (대연동)', NULL,
       '남구 대연동에서 찾을 수 있는 고깃집입니다. 가장 가까운 지하철역은 대연역(부산2호선)이고, 직선거리는 약 230m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1331001, 129.0922861, '26411049'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '26411049')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '꿈꾸는황소' AND r.address = '부산 남구 유엔평화로 21 (대연동)');

-- 연제구 · 일식 · 카카오 11561405
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '서울왕돈까스', '부산 연제구 법원남로10번길 23-1 (거제동)', '051-853-0889',
       '연제구 거제동 동네의 돈가스·우동집입니다. 가장 가까운 지하철역은 거제역(동해선)이고, 직선거리는 약 230m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1914284, 129.0754201, '11561405'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '11561405')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '서울왕돈까스' AND r.address = '부산 연제구 법원남로10번길 23-1 (거제동)');

-- 금정구 · 중식 · 카카오 1720617005
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '수림식당', '부산 금정구 금샘로 7 (장전동)', '070-7779-1931',
       '금정구 장전동에서 찾을 수 있는 중식당입니다. 가장 가까운 지하철역은 온천장역(부산1호선)이고, 직선거리는 약 1.1km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2266492, 129.0777248, '1720617005'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1720617005')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '수림식당' AND r.address = '부산 금정구 금샘로 7 (장전동)');

-- 사하구 · 분식 · 카카오 11256682
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '동아분식', '부산 사하구 낙동대로516번길 47 (하단동)', '051-292-9786',
       '사하구 하단동에 자리한 분식집입니다. 가장 가까운 지하철역은 하단역(부산1호선)이고, 직선거리는 약 760m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1130577, 128.9657397, '11256682'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '11256682')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '동아분식' AND r.address = '부산 사하구 낙동대로516번길 47 (하단동)');

-- 사상구 · 카페·디저트 · 카카오 537522232
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '우차 본점', '부산 사상구 광장로81번길 48 (괘법동)', NULL,
       '사상구 괘법동에서 찾을 수 있는 카페입니다. 가장 가까운 지하철역은 사상역(부산2호선)이고, 직선거리는 약 210m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1645741, 128.9844542, '537522232'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '537522232')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '우차 본점' AND r.address = '부산 사상구 광장로81번길 48 (괘법동)');

-- 북구 · 양식 · 카카오 26524266
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '흥부네화덕', '부산 북구 용당로20번길 6 (화명동)', NULL,
       '북구 화명동에 자리한 이탈리안 레스토랑입니다. 가장 가까운 지하철역은 화명역(부산2호선)이고, 직선거리는 약 650m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2321438, 129.0083267, '26524266'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '26524266')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '흥부네화덕' AND r.address = '부산 북구 용당로20번길 6 (화명동)');

-- 강서구 · 한식 · 카카오 15477091
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '김가네가야밀면', '부산 강서구 공항앞길 25 (대저2동)', '051-973-3390',
       '강서구 대저2동에 자리한 국숫집입니다. 가장 가까운 지하철역은 덕두역(부산김해경전철)이고, 직선거리는 약 260m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1796852, 128.9536272, '15477091'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '15477091')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '김가네가야밀면' AND r.address = '부산 강서구 공항앞길 25 (대저2동)');

-- 기장군 · 해산물 · 카카오 453682966
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '어부밥상', '부산 기장군 일광읍 일역길 92 (삼성리)', '010-8282-5066',
       '기장군 삼성리에 자리한 생선·해물 요리집입니다. 가장 가까운 지하철역은 일광역(동해선)이고, 직선거리는 약 600m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.2621976, 129.2322793, '453682966'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '453682966')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '어부밥상' AND r.address = '부산 기장군 일광읍 일역길 92 (삼성리)');

-- 영도구 · 고기·구이 · 카카오 262483809
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '태종아리랑', '부산 영도구 와치로 328 (동삼동)', '051-404-9292',
       '영도구 동삼동에서 찾을 수 있는 고깃집입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 4.6km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.0723667, 129.0747961, '262483809'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '262483809')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '태종아리랑' AND r.address = '부산 영도구 와치로 328 (동삼동)');

-- 서구 · 일식 · 카카오 588883328
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '키세츠', '부산 서구 부용로 6-2 (서대신동1가)', '051-923-7766',
       '서구 서대신동1가에 자리한 일식당입니다. 가장 가까운 지하철역은 동대신역(부산1호선)이고, 직선거리는 약 220m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1087318, 129.0162181, '588883328'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '588883328')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '키세츠' AND r.address = '부산 서구 부용로 6-2 (서대신동1가)');

-- 해운대구 · 분식 · 카카오 20522414
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '빨간떡볶이', '부산 해운대구 우동1로20번길 74', '051-743-2814',
       '해운대구 우동 동네의 떡볶이집입니다. 가장 가까운 지하철역은 해운대역(부산2호선)이고, 직선거리는 약 260m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1655324, 129.1605064, '20522414'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '20522414')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '빨간떡볶이' AND r.address = '부산 해운대구 우동1로20번길 74');

-- 수영구 · 카페·디저트 · 카카오 1812835877
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '일리카이트', '부산 수영구 광남로 240-1 (민락동)', '010-5445-2237',
       '수영구 민락동 동네의 카페입니다. 가장 가까운 지하철역은 민락역(부산2호선)이고, 직선거리는 약 950m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1588870, 129.1251820, '1812835877'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1812835877')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '일리카이트' AND r.address = '부산 수영구 광남로 240-1 (민락동)');

-- 부산진구 · 양식 · 카카오 1927087976
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '이재모피자 서면 중앙점(3호점)', '부산 부산진구 중앙대로691번길 5 (부전동)', '051-802-1478',
       '부산진구 부전동에 자리한 피자 가게입니다. 가장 가까운 지하철역은 서면역(부산2호선)이고, 직선거리는 약 370m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1542935, 129.0586867, '1927087976'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1927087976')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '이재모피자 서면 중앙점(3호점)' AND r.address = '부산 부산진구 중앙대로691번길 5 (부전동)');

-- 중구 · 한식 · 카카오 23636374
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '한양왕순대 돼지국밥', '부산 중구 해관로 20-1 (중앙동1가)', '051-245-9138',
       '중구 중앙동1가에서 찾을 수 있는 국밥집입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 320m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1006185, 129.0358941, '23636374'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '23636374')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '한양왕순대 돼지국밥' AND r.address = '부산 중구 해관로 20-1 (중앙동1가)');

-- 동구 · 해산물 · 카카오 461872122
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '창현수산', '부산 동구 범일로90번길 16-9 (범일동)', '051-639-5000',
       '동구 범일동에 자리한 횟집입니다. 가장 가까운 지하철역은 범일역(부산1호선)이고, 직선거리는 약 400m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1375868, 129.0614417, '461872122'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '461872122')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '창현수산' AND r.address = '부산 동구 범일로90번길 16-9 (범일동)');

-- 동래구 · 고기·구이 · 카카오 1427421810
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '지존소곱창 동래점', '부산 동래구 명륜로129번다길 15-1 (명륜동)', '051-556-3247',
       '동래구 명륜동 동네의 곱창·막창집입니다. 가장 가까운 지하철역은 동래역(부산1호선)이고, 직선거리는 약 90m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.2059674, 129.0793233, '1427421810'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1427421810')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '지존소곱창 동래점' AND r.address = '부산 동래구 명륜로129번다길 15-1 (명륜동)');

-- 남구 · 일식 · 카카오 17264333
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '다다우동 대연동본점', '부산 남구 유엔평화로 7-1 (대연동)', '051-645-7733',
       '남구 대연동 동네의 돈가스·우동집입니다. 가장 가까운 지하철역은 대연역(부산2호선)이고, 직선거리는 약 100m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1342407, 129.0921990, '17264333'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '17264333')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '다다우동 대연동본점' AND r.address = '부산 남구 유엔평화로 7-1 (대연동)');

-- 연제구 · 중식 · 카카오 1404724633
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '메이리', '부산 연제구 거제시장로 3 (연산동)', '051-853-0502',
       '연제구 연산동 동네의 중식당입니다. 가장 가까운 지하철역은 시청역(부산1호선)이고, 직선거리는 약 340m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1802836, 129.0728602, '1404724633'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1404724633')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '메이리' AND r.address = '부산 연제구 거제시장로 3 (연산동)');

-- 금정구 · 분식 · 카카오 18717281
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '맛나분식', '부산 금정구 서동시장길 42-4', '051-522-9757',
       '금정구 서동에서 찾을 수 있는 분식집입니다. 가장 가까운 지하철역은 서동역(부산4호선)이고, 직선거리는 약 720m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.2164163, 129.1006599, '18717281'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '18717281')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '맛나분식' AND r.address = '부산 금정구 서동시장길 42-4');

-- 사하구 · 카페·디저트 · 카카오 1227412268
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '그랑비', '부산 사하구 신산북로57번길 40 (신평동)', '070-7585-5740',
       '사하구 신평동 동네의 카페입니다. 가장 가까운 지하철역은 동매역(부산1호선)이고, 직선거리는 약 380m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0927308, 128.9713818, '1227412268'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1227412268')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '그랑비' AND r.address = '부산 사하구 신산북로57번길 40 (신평동)');

-- 사상구 · 양식 · 카카오 20955951
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '올리브장작 사상점', '부산 사상구 광장로 101 (괘법동)', NULL,
       '사상구 괘법동 동네의 피자 가게입니다. 가장 가까운 지하철역은 사상역(부산김해경전철)이고, 직선거리는 약 150m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1629242, 128.9874648, '20955951'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '20955951')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '올리브장작 사상점' AND r.address = '부산 사상구 광장로 101 (괘법동)');

-- 북구 · 한식 · 카카오 860996763
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '진국정돼지국밥 본점', '부산 북구 금곡대로303번길 80 (화명동)', '010-8527-8799',
       '북구 화명동 동네의 국밥집입니다. 가장 가까운 지하철역은 화명역(부산2호선)이고, 직선거리는 약 430m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2360675, 129.0091374, '860996763'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '860996763')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '진국정돼지국밥 본점' AND r.address = '부산 북구 금곡대로303번길 80 (화명동)');

-- 강서구 · 해산물 · 카카오 10729458
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '장룡수산 본점', '부산 강서구 낙동남로 749 (녹산동)', '051-971-8077',
       '강서구 녹산동에서 찾을 수 있는 장어구이집입니다. 가장 가까운 지하철역은 신평역(부산1호선)이고, 직선거리는 약 6.5km입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1214570, 128.8965157, '10729458'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '10729458')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '장룡수산 본점' AND r.address = '부산 강서구 낙동남로 749 (녹산동)');

-- 기장군 · 고기·구이 · 카카오 228943144
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '꽃나라', '부산 기장군 정관읍 병산로 201 (병산리)', '051-728-6903',
       '기장군 병산리에서 찾을 수 있는 고깃집입니다. 가장 가까운 지하철역은 좌천역(동해선)이고, 직선거리는 약 6.6km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.3453417, 129.1851292, '228943144'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '228943144')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '꽃나라' AND r.address = '부산 기장군 정관읍 병산로 201 (병산리)');

-- 영도구 · 일식 · 카카오 1477254839
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '해로', '부산 영도구 남항새싹4길 1 (영선동4가)', '0507-1364-9691',
       '영도구 영선동4가 동네의 일식당입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 1.8km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0829571, 129.0414737, '1477254839'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1477254839')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '해로' AND r.address = '부산 영도구 남항새싹4길 1 (영선동4가)');

-- 서구 · 중식 · 카카오 672457112
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '짬뽕의신', '부산 서구 대청로6번길 30 (토성동3가)', '010-2894-4610',
       '서구 토성동3가에서 찾을 수 있는 중식당입니다. 가장 가까운 지하철역은 토성역(부산1호선)이고, 직선거리는 약 140m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1019187, 129.0203378, '672457112'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '672457112')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '짬뽕의신' AND r.address = '부산 서구 대청로6번길 30 (토성동3가)');

-- 해운대구 · 카페·디저트 · 카카오 965653384
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '모모스커피 마린시티점', '부산 해운대구 마린시티1로 91 (우동)', '051-715-7034',
       '해운대구 우동에 자리한 커피 전문점입니다. 가장 가까운 지하철역은 동백역(부산2호선)이고, 직선거리는 약 830m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1544535, 129.1443967, '965653384'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '965653384')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '모모스커피 마린시티점' AND r.address = '부산 해운대구 마린시티1로 91 (우동)');

-- 수영구 · 양식 · 카카오 25505923
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '매드독스 광안리점', '부산 수영구 광안해변로 235 (민락동)', '051-753-3600',
       '수영구 민락동에서 찾을 수 있는 피자 가게입니다. 가장 가까운 지하철역은 광안역(부산2호선)이고, 직선거리는 약 700m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1546173, 129.1197855, '25505923'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '25505923')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '매드독스 광안리점' AND r.address = '부산 수영구 광안해변로 235 (민락동)');

-- 부산진구 · 한식 · 카카오 8548900
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '춘하추동밀면 서면본점', '부산 부산진구 서면문화로 48-1 (부전동)', '051-809-8659',
       '부산진구 부전동에서 찾을 수 있는 냉면·밀면집입니다. 가장 가까운 지하철역은 부전역(동해선)이고, 직선거리는 약 460m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1614673, 129.0555228, '8548900'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '8548900')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '춘하추동밀면 서면본점' AND r.address = '부산 부산진구 서면문화로 48-1 (부전동)');

-- 중구 · 해산물 · 카카오 1655271667
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '영도다리횟집', '부산 중구 자갈치해안로 73 (남포동4가)', '051-245-0468',
       '중구 남포동4가에서 찾을 수 있는 횟집입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 170m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0972812, 129.0330633, '1655271667'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1655271667')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '영도다리횟집' AND r.address = '부산 중구 자갈치해안로 73 (남포동4가)');

-- 동구 · 고기·구이 · 카카오 16862998
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '대지집숯불갈비', '부산 동구 범일로89번길 20 (범일동)', '051-644-5486',
       '동구 범일동 동네의 갈빗집입니다. 가장 가까운 지하철역은 범일역(부산1호선)이고, 직선거리는 약 260m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1384837, 129.0589368, '16862998'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '16862998')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '대지집숯불갈비' AND r.address = '부산 동구 범일로89번길 20 (범일동)');

-- 동래구 · 일식 · 카카오 596401302
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '요코', '부산 동래구 명륜로139번길 17 (명륜동)', '010-2824-4418',
       '동래구 명륜동에 자리한 일식집입니다. 가장 가까운 지하철역은 동래역(부산1호선)이고, 직선거리는 약 240m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2061960, 129.0810704, '596401302'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '596401302')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '요코' AND r.address = '부산 동래구 명륜로139번길 17 (명륜동)');

-- 남구 · 중식 · 카카오 26982675
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '이가해물짬뽕', '부산 남구 유엔평화로 119 (대연동)', '051-625-5923',
       '남구 대연동에 자리한 중식당입니다. 가장 가까운 지하철역은 대연역(부산2호선)이고, 직선거리는 약 1.1km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1255507, 129.0959056, '26982675'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '26982675')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '이가해물짬뽕' AND r.address = '부산 남구 유엔평화로 119 (대연동)');

-- 연제구 · 분식 · 카카오 23638754
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '명성분식', '부산 연제구 거제대로178번길 55 (거제동)', '051-861-0660',
       '연제구 거제동에 자리한 분식집입니다. 가장 가까운 지하철역은 거제해맞이역(동해선)이고, 직선거리는 약 490m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1838225, 129.0733277, '23638754'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '23638754')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '명성분식' AND r.address = '부산 연제구 거제대로178번길 55 (거제동)');

-- 금정구 · 카페·디저트 · 카카오 54054644
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '보노베리', '부산 금정구 장전온천천로 67-1 (장전동)', '051-514-1421',
       '금정구 장전동에 자리한 디저트 카페입니다. 가장 가까운 지하철역은 부산대역(부산1호선)이고, 직선거리는 약 160m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.2310018, 129.0888165, '54054644'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '54054644')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '보노베리' AND r.address = '부산 금정구 장전온천천로 67-1 (장전동)');

-- 사하구 · 양식 · 카카오 1806565842
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '도심', '부산 사하구 감천로67번길 22 (감천동)', '010-7172-5488',
       '사하구 감천동 동네의 햄버거 가게입니다. 가장 가까운 지하철역은 괴정역(부산1호선)이고, 직선거리는 약 1.2km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0907504, 128.9993071, '1806565842'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1806565842')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '도심' AND r.address = '부산 사하구 감천로67번길 22 (감천동)');

-- 사상구 · 한식 · 카카오 10928210
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '합천일류돼지국밥 사상점', '부산 사상구 광장로 34 (괘법동)', '051-317-2478',
       '사상구 괘법동에서 찾을 수 있는 국밥집입니다. 가장 가까운 지하철역은 괘법르네시떼역(부산김해경전철)이고, 직선거리는 약 250m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1622621, 128.9800798, '10928210'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '10928210')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '합천일류돼지국밥 사상점' AND r.address = '부산 사상구 광장로 34 (괘법동)');

-- 북구 · 해산물 · 카카오 9955031
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '웅천집', '부산 북구 금곡대로616번길 7-14 (금곡동)', '051-332-8740',
       '북구 금곡동에서 찾을 수 있는 횟집입니다. 가장 가까운 지하철역은 동원역(부산2호선)이고, 직선거리는 약 510m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.2625724, 129.0153116, '9955031'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '9955031')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '웅천집' AND r.address = '부산 북구 금곡대로616번길 7-14 (금곡동)');

-- 강서구 · 고기·구이 · 카카오 1091240199
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '진심돈 명지점', '부산 강서구 명지국제6로220번길 7-1 (명지동)', '051-292-6438',
       '강서구 명지동 동네의 삼겹살집입니다. 가장 가까운 지하철역은 신평역(부산1호선)이고, 직선거리는 약 3.4km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.0950476, 128.9234335, '1091240199'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1091240199')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '진심돈 명지점' AND r.address = '부산 강서구 명지국제6로220번길 7-1 (명지동)');

-- 기장군 · 일식 · 카카오 27578332
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '우동집', '부산 기장군 기장읍 차성로 296-1 (대라리)', '051-721-8005',
       '기장군 대라리에서 찾을 수 있는 돈가스·우동집입니다. 가장 가까운 지하철역은 기장역(동해선)이고, 직선거리는 약 470m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.2439568, 129.2137671, '27578332'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '27578332')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '우동집' AND r.address = '부산 기장군 기장읍 차성로 296-1 (대라리)');

-- 영도구 · 중식 · 카카오 334125703
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '일구향만두', '부산 영도구 절영로49번길 24 (남항동1가)', '051-418-7285',
       '영도구 남항동1가 동네의 중식당입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 1.0km입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.0895363, 129.0397213, '334125703'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '334125703')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '일구향만두' AND r.address = '부산 영도구 절영로49번길 24 (남항동1가)');

-- 서구 · 분식 · 카카오 17085859
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '아그집', '부산 서구 충무대로 43 (암남동)', '051-231-6708',
       '서구 암남동에 자리한 분식집입니다. 가장 가까운 지하철역은 자갈치역(부산1호선)이고, 직선거리는 약 2.2km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0788998, 129.0174788, '17085859'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '17085859')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '아그집' AND r.address = '부산 서구 충무대로 43 (암남동)');

-- 해운대구 · 양식 · 카카오 22379193
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '버거인뉴욕', '부산 해운대구 해운대해변로298번길 9 (중동)', NULL,
       '해운대구 중동에서 찾을 수 있는 햄버거 가게입니다. 가장 가까운 지하철역은 해운대역(부산2호선)이고, 직선거리는 약 610m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1609296, 129.1646807, '22379193'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '22379193')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '버거인뉴욕' AND r.address = '부산 해운대구 해운대해변로298번길 9 (중동)');

-- 수영구 · 한식 · 카카오 14635779
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '수변최고돼지국밥 민락본점', '부산 수영구 광안해변로370번길 9-32 (민락동)', '051-754-9222',
       '수영구 민락동에서 찾을 수 있는 국밥집입니다. 가장 가까운 지하철역은 동백역(부산2호선)이고, 직선거리는 약 1.4km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1566735, 129.1342702, '14635779'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '14635779')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '수변최고돼지국밥 민락본점' AND r.address = '부산 수영구 광안해변로370번길 9-32 (민락동)');

-- 부산진구 · 해산물 · 카카오 18827055
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '매일매일도매횟집', '부산 부산진구 동평로 73-1 (당감동)', NULL,
       '부산진구 당감동에서 찾을 수 있는 횟집입니다. 가장 가까운 지하철역은 가야역(부산2호선)이고, 직선거리는 약 1.2km입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1654005, 129.0376309, '18827055'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '18827055')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '매일매일도매횟집' AND r.address = '부산 부산진구 동평로 73-1 (당감동)');

-- 중구 · 고기·구이 · 카카오 7886000
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '백화양곱창 6호', '부산 중구 자갈치로23번길 6 (남포동6가)', '051-245-2086',
       '중구 남포동6가 동네의 곱창·막창집입니다. 가장 가까운 지하철역은 자갈치역(부산1호선)이고, 직선거리는 약 90m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.0970021, 129.0270688, '7886000'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '7886000')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '백화양곱창 6호' AND r.address = '부산 중구 자갈치로23번길 6 (남포동6가)');

-- 동구 · 일식 · 카카오 11508847
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '경양식달과6펜스', '부산 동구 중앙대로226번길 7-2 (초량동)', '0503-5264-2105',
       '동구 초량동에 자리한 돈가스·우동집입니다. 가장 가까운 지하철역은 부산역(부산1호선)이고, 직선거리는 약 360m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1169363, 129.0420351, '11508847'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '11508847')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '경양식달과6펜스' AND r.address = '부산 동구 중앙대로226번길 7-2 (초량동)');

-- 동래구 · 중식 · 카카오 10101849
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '태백관', '부산 동래구 충렬대로285번길 31 (칠산동)', '051-556-6663',
       '동래구 칠산동에 자리한 중식당입니다. 가장 가까운 지하철역은 낙민역(부산4호선)이고, 직선거리는 약 180m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.2018495, 129.0909130, '10101849'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '10101849')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '태백관' AND r.address = '부산 동래구 충렬대로285번길 31 (칠산동)');

-- 남구 · 분식 · 카카오 25974205
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '정분식', '부산 남구 동명로146번길 138 (용호동)', '051-622-4658',
       '남구 용호동 동네의 분식집입니다. 가장 가까운 지하철역은 경성대.부경대역(부산2호선)이고, 직선거리는 약 2.9km입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1133378, 129.1117053, '25974205'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '25974205')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '정분식' AND r.address = '부산 남구 동명로146번길 138 (용호동)');

-- 연제구 · 카페·디저트 · 카카오 1780494946
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '카페칵터스', '부산 연제구 고분로13번길 68 (연산동)', '051-863-8900',
       '연제구 연산동에서 찾을 수 있는 카페입니다. 가장 가까운 지하철역은 연산역(부산3호선)이고, 직선거리는 약 490m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1879859, 129.0865960, '1780494946'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1780494946')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '카페칵터스' AND r.address = '부산 연제구 고분로13번길 68 (연산동)');

-- 금정구 · 양식 · 카카오 12811824
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '델라고 부산대점', '부산 금정구 금강로 253-1 (장전동)', '051-515-1504',
       '금정구 장전동에서 찾을 수 있는 이탈리안 레스토랑입니다. 가장 가까운 지하철역은 부산대역(부산1호선)이고, 직선거리는 약 440m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.2308029, 129.0847807, '12811824'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '양식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '12811824')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '델라고 부산대점' AND r.address = '부산 금정구 금강로 253-1 (장전동)');

-- 사하구 · 한식 · 카카오 13108935
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '오거리밀면전문점', '부산 사하구 괴정로 10 (하단동)', '051-207-6369',
       '사하구 하단동 동네의 냉면·밀면집입니다. 가장 가까운 지하철역은 하단역(부산1호선)이고, 직선거리는 약 300m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1038066, 128.9653771, '13108935'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '한식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '13108935')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '오거리밀면전문점' AND r.address = '부산 사하구 괴정로 10 (하단동)');

-- 사상구 · 해산물 · 카카오 471534691
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '아이싱싱회', '부산 사상구 광장로37번길 63 (괘법동)', '051-315-0525',
       '사상구 괘법동에서 찾을 수 있는 횟집입니다. 가장 가까운 지하철역은 괘법르네시떼역(부산김해경전철)이고, 직선거리는 약 410m입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.1657932, 128.9808886, '471534691'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '해산물'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '471534691')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '아이싱싱회' AND r.address = '부산 사상구 광장로37번길 63 (괘법동)');

-- 북구 · 고기·구이 · 카카오 7975461
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '신라농원', '부산 북구 기찰로 7 (덕천동)', '051-336-7700',
       '북구 덕천동에 자리한 고깃집입니다. 가장 가까운 지하철역은 덕천역(부산3호선)이고, 직선거리는 약 150m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.2116753, 129.0059578, '7975461'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '고기·구이'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '7975461')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '신라농원' AND r.address = '부산 북구 기찰로 7 (덕천동)');

-- 강서구 · 일식 · 카카오 2000501588
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '와카바 서부산유통단지점', '부산 강서구 유통단지1로49번길 16 (대저2동)', '051-973-4294',
       '강서구 대저2동에서 찾을 수 있는 일식당입니다. 가장 가까운 지하철역은 서부산유통지구역(부산김해경전철)이고, 직선거리는 약 70m입니다. 메뉴와 가격, 영업시간은 카카오맵 장소 정보에서 확인해 주세요.',
       35.1660992, 128.9556287, '2000501588'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '일식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '2000501588')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '와카바 서부산유통단지점' AND r.address = '부산 강서구 유통단지1로49번길 16 (대저2동)');

-- 기장군 · 중식 · 카카오 1208949473
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '오가다짬뽕', '부산 기장군 기장읍 연화1길 157 (연화리)', '051-723-3456',
       '기장군 연화리에 자리한 중식당입니다. 가장 가까운 지하철역은 오시리아역(동해선)이고, 직선거리는 약 2.9km입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.2178080, 129.2266374, '1208949473'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '중식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '1208949473')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '오가다짬뽕' AND r.address = '부산 기장군 기장읍 연화1길 157 (연화리)');

-- 영도구 · 분식 · 카카오 18887285
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '백설대학', '부산 영도구 동삼로28번길 6 (동삼동)', '051-404-5039',
       '영도구 동삼동 동네의 분식집입니다. 가장 가까운 지하철역은 남포역(부산1호선)이고, 직선거리는 약 4.2km입니다. 방문 전에 카카오맵 장소 정보에서 영업시간과 쉬는 날을 확인하면 좋습니다.',
       35.0764052, 129.0721951, '18887285'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '분식'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '18887285')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '백설대학' AND r.address = '부산 영도구 동삼로28번길 6 (동삼동)');

-- 서구 · 카페·디저트 · 카카오 930899574
INSERT INTO restaurant (member_id, category_id, name, address, phone, description, latitude, longitude, kakao_place_id)
SELECT m.id, c.id, '쿠키담', '부산 서구 대영로 11 (서대신동2가)', NULL,
       '서구 서대신동2가에서 찾을 수 있는 디저트 카페입니다. 가장 가까운 지하철역은 서대신역(부산1호선)이고, 직선거리는 약 120m입니다. 자세한 메뉴와 사진은 카카오맵 장소 정보에서 볼 수 있습니다.',
       35.1105217, 129.0133307, '930899574'
FROM (SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1) m
JOIN category c ON c.name = '카페·디저트'
WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '930899574')
  AND NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.name = '쿠키담' AND r.address = '부산 서구 대영로 11 (서대신동2가)');
