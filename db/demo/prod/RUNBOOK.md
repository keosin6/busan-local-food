# 운영 시연 데이터 적용 절차

대상: 운영 DB `busan_local_food`. 적용 전 반드시 백업한다. 이 문서는 절차만 적는다. 실행 기록은 PR 또는 배포 보고서에 남긴다.

## 전제 확인 (읽기 전용)
1. SQL 001~010이 모두 적용되어 있는지 확인한다.
   - `SHOW TABLES;`에 `ai_review_summary`, `favorite`, `review`가 있어야 한다.
   - `SELECT COUNT(*) FROM restaurant WHERE kakao_place_id IS NOT NULL;` 결과가 128이어야 한다. 아니면 010 적용 상태를 먼저 맞춘다.
2. ADMIN 회원이 1명 이상인지 확인한다. `SELECT COUNT(*) FROM member WHERE role='ADMIN';`
3. 이 시드는 ADMIN 회원을 만들지 않는다. ADMIN이 없으면 아무 행도 들어가지 않는다.

## 백업
```bash
sudo mysqldump --single-transaction --routines --triggers --events busan_local_food > /root/busan_local_food_before_demo_$(date +%Y%m%d-%H%M%S).sql
```
백업 파일은 삭제하지 않는다.

## 적용 (DB 관리자 접속: `sudo mysql busan_local_food`)
세션 변수가 켜져 있어야만 행이 들어간다.
```bash
sudo mysql --default-character-set=utf8mb4 busan_local_food -e "SET @hankki_prod_demo = 1; SOURCE /tmp/busan-install/prod_demo_seed.sql;"
```
재실행해도 행이 늘지 않는다.

## 적용 후 확인 (읽기 전용)
기대값: 맛집 131, 시연 가게 3, 실제 맛집 128(카카오 ID 보유), 시연 회원 6, 시연 리뷰 13, 시연 찜 6, 요약 3, 관리자 1, 실제 맛집 리뷰 0.
```sql
SELECT COUNT(*) FROM restaurant;
SELECT COUNT(*) FROM restaurant WHERE name LIKE '[시연] %';
SELECT COUNT(*) FROM review v JOIN restaurant r ON r.id = v.restaurant_id WHERE r.name LIKE '[시연] %';
SELECT COUNT(*) FROM review v JOIN restaurant r ON r.id = v.restaurant_id WHERE r.kakao_place_id IS NOT NULL;
```

## 되돌리기 (시연 데이터만)
```sql
DELETE FROM restaurant WHERE name LIKE '[시연] %';        -- 리뷰·찜·요약은 FK CASCADE로 함께 지워진다
DELETE FROM member WHERE email LIKE 'demo-member%@demo.invalid';
```
실제 맛집, 실제 회원, 관리자 계정은 건드리지 않는다.

## 주의
- 시연 회원은 비밀번호 로그인이 불가능하다 (`password_hash` NULL). 공통 비밀번호는 없다.
- 시연 가게 이름과 리뷰 내용에 `[시연]` 표시가 붙어 있다. 화면에서 실제 리뷰와 구분된다.
- 이미지 메타데이터와 삭제 대기 작업은 넣지 않는다 (S3 객체 키를 만들지 않는다).
