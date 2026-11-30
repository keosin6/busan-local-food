# busan-local-food
부산 지역 기반 맛집 정보 및 리뷰 공유 플랫폼

사용자가 부산의 맛집을 등록·검색하고, 리뷰와 평점을 남기며, AI가 요약한 리뷰와 AI 맛집 추천을 받을 수 있는 웹 서비스입니다.

> **현재 상태 (`main` 기준, 기준 커밋 `4a2a11c`):** 프로젝트 기본 골격과 F1-01 회원·인증의 기반이 `main`에 구현되었습니다. 구현된 기반: 회원가입·로그인 검증 서비스, JWT Access Token 발급·검증, Refresh Token 발급·회전·재사용 탐지·로그아웃 폐기 서비스, 인증 요청 제한 서비스 R1~R10, 회원가입 요청 제한 HTTP 필터와 공통 HTTP 429 응답(PR #17), API 전용 JWT 인증 필터, API용 STATELESS SecurityFilterChain과 화면용 세션 SecurityFilterChain 분리, Bearer 및 `access_token` 쿠키 인증, API CSRF 정책(PR #19), API 인증 HTTP 5종과 JWT 쿠키 발급·갱신·만료, 로그인·재발급의 요청 제한 HTTP 연결(PR #23), 화면 회원가입·로그인·로그아웃과 화면 세션, T12 서버 측 로그아웃 승인(PR #25, PR #26). **Google 로그인과 Google 신규 가입은 `main` 병합 완료 (PR #28, merge commit `37df8e0`):** Google 로그인 시작(`/oauth2/authorization/google`)과 콜백(`/login/oauth2/code/google`), Google 연결 회원의 로그인, 같은 이메일의 기존 회원은 자동 연결하지 않고 안내, 미검증 이메일 거부, 신규 Google 회원의 닉네임 설정 화면(`/signup/google/nickname`)과 가입 완료 뒤 세션·JWT 발급, Google 로그인 요청 제한(IP별 15분 10회)과 닉네임 제출 요청 제한(IP별 1시간 5회). **Google 계정 연동·해제와 로컬 비밀번호 설정은 `main` 병합 완료 (PR #30, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`):** 로그인한 회원의 Google 계정 연결(`POST /mypage/google/link`, 콜백 뒤에도 기존 로그인 세션과 JWT 유지), 연결 해제(`POST /mypage/google/unlink`, 현재 비밀번호 확인, 비밀번호가 없는 회원은 먼저 설정해야 함), Google 전용 회원의 로컬 비밀번호 설정(`GET·POST /mypage/password`, 비밀번호 변경은 미지원), 로그인 회원 전용 마이페이지(`/mypage`, 미인증은 `/login`으로 이동), 화면용 429 안내 페이지(`/rate-limited`, GET과 POST 모두 처리, 재로그인 없이 대기 시간만 안내), Google 연결 시작·콜백의 요청 제한 공유(IP별 15분 10회). **프런트엔드 Access Token 자동 갱신(T13)은 `main` 병합 완료(PR #32, merge commit `31525ba`)입니다. 프런트엔드 429 처리(T20)는 PR #33(merge commit `d861d808f930d42519bb717ef978804460c7f24e`)으로 `main` 병합 완료되었습니다. 429는 인증 만료가 아니므로 쿠키와 화면 세션을 유지하고, 응답의 `Retry-After`로 재시도 가능한 시점을 안내합니다. 자동 재요청은 하지 않으며 사용자가 직접 다시 요청합니다. **맛집 등록·수정 화면 세션 인증 보호는 `main` 병합 완료(PR #35, merge commit `57a1bcef6c33779a351f053a0bce9d19c67aa00c`)입니다.** `/restaurants/new`와 `/restaurants/{id}/edit`는 화면 세션이 있어야 하며, 없으면 `/login`으로 보냅니다. JWT 쿠키만으로는 화면 인증되지 않고, 화면 POST의 CSRF 보호는 유지됩니다. **맛집 관리(F1-02)는 `main` 병합 완료 (PR #37, merge commit `1f885dd`):** 카테고리 목록과 시드 10개, 맛집 목록·검색(이름·주소)·정렬(최신순·평점순)·페이지 이동(검색 조건 유지), 맛집 상세, 맛집 등록·수정·삭제(작성자 본인만, 관리자 우회 없음), 위도·경도 쌍 검증. **맛집 이미지(F1-03)는 `main` 병합 완료 (PR #39, merge commit `123db18`):** 수정 화면에서 JPEG·PNG·WEBP 사진을 한 장 5MB 이하, 최대 5장까지 올리고 지울 수 있습니다. 목록 썸네일과 상세 갤러리에 표시합니다. 삭제는 DB 커밋 뒤 S3에서 지우며, 실패한 객체 키는 `storage_delete_task`에 남깁니다. 실제 AWS 버킷 연결과 EC2 IAM 권한은 배포 단계에서 확인합니다. 삭제 실패 객체의 자동 재시도는 없습니다. 관리자가 수동으로 재시도할 수 있도록 F1-09에서 구현했고, PR #48로 `main`에 병합 완료되었습니다(merge commit `4a2a11c`). **맛집 리뷰(F1-04)는 `main` 병합 완료 (PR #41, merge commit `0f8b1f8`):** 맛집 상세에서 로그인한 회원이 평점 1~5점과 내용(1~500자)을 남기며, 맛집마다 한 번만 쓸 수 있습니다. 본인 리뷰만 삭제할 수 있고, 평균 평점과 리뷰 수는 리뷰 행에서 다시 계산합니다. 리뷰가 남아 있는 회원은 FK RESTRICT로 DB에서 삭제되지 않습니다(회원 탈퇴 기능은 T1 결정에 따라 이번 F1-09 범위에서 제외했습니다). **AI 리뷰 요약(F1-05)은 `main` 병합 완료 (PR #43, merge commit `39532fa`):** 맛집 리뷰가 3개 이상이면 Spring AI OpenAI 스타터(1.1.8)로 OpenRouter를 호출해 요약을 만들고 DB(`ai_review_summary`, SQL 007)에 캐싱합니다. 리뷰를 쓰거나 지우거나 맛집을 지우면 캐시를 지우고, 다음 상세 요청에서 다시 만듭니다. 같은 맛집의 동시 요청은 한 번의 생성을 공유합니다. 요약이 실패해도 상세 화면은 안내 문구와 함께 정상 표시합니다. 실제 OpenRouter 호출과 운영 키·모델 설정은 아직 검증하지 않았습니다. 키나 모델이 없으면 외부 호출 없이 `UNAVAILABLE`입니다. **찜(F1-06)은 `main` 병합 완료 (PR #45, merge commit `c9cb668`):** 맛집 상세 화면에서 로그인한 회원이 찜하거나 찜을 취소할 수 있고, 찜 수를 봅니다. 내 찜 목록은 `/favorites` 화면과 `GET /api/me/favorites`에서 봅니다. 찜 테이블은 SQL 008(`favorite`)입니다. 맛집 목록과 홈의 카드에도 찜 버튼이 있습니다. 브라우저 화면은 검증하지 않았습니다. **AI 맛집 추천(F1-07)은 `main` 병합 완료 (PR #46, merge commit `9206026`):** 로그인 회원이 취향을 입력하면 최근 등록된 맛집 최대 100곳 가운데서 OpenRouter가 최대 5곳을 골라 추천 이유와 함께 보여 줍니다. 화면 `/recommend`와 API `POST /api/recommendations`로 씁니다. 추천 결과는 저장하지 않습니다. 키나 모델이 없거나 AI가 실패하면 다시 시도하라고 안내합니다. 실제 OpenRouter 호출과 브라우저 화면은 아직 검증하지 않았습니다. **메인 홈페이지(F1-08)는 `main` 병합 완료 (PR #47, merge commit `7b20233`):** `/`에서 서비스 소개, 검색 진입, 카테고리 탐색, 최신 등록 맛집 8곳을 보여 줍니다. 비회원도 볼 수 있습니다. **관리자 기능(F1-09)은 `main` 병합 완료 (PR #48, merge commit `4a2a11c`):** 관리자 화면 `/admin`과 API `/api/admin/**`에서 대시보드, 맛집·리뷰 관리, 회원 조회, S3 삭제 재시도를 제공합니다. 관리자 권한은 서버에서 검사합니다. 회원 정지·탈퇴·권한 변경 기능은 이번 F1-09 범위에서 제외했습니다(T1, T2). 최초 관리자는 MySQL에서 직접 지정합니다.

**구현된 맛집 경로:** 화면 `/`, `/restaurants`, `/restaurants/{id}`(공개), `/restaurants/new`와 `/restaurants/{id}/edit`(로그인 필요, 수정은 작성자만), 화면 삭제 `POST /restaurants/{id}/delete`(로그인 필요, 작성자만, 확인 대화상자 포함). API `GET /api/categories`, `GET /api/restaurants`, `GET /api/restaurants/{id}`(공개), `POST /api/restaurants`, `PUT /api/restaurants/{id}`, `DELETE /api/restaurants/{id}`(JWT 필요, 수정·삭제는 작성자만). 이미지는 수정 화면에서 올리고 지우며, API는 `POST /api/restaurants/{id}/images`, `DELETE /api/restaurants/{id}/images/{imageId}`입니다. 리뷰는 맛집 상세 화면에서 쓰고 지우며, API는 `GET·POST /api/restaurants/{id}/reviews`, `DELETE /api/reviews/{reviewId}`입니다. AI 요약은 `GET /api/restaurants/{id}/summary`(공개)입니다.

**콘텐츠 화면 (공개):** 공지사항 `/notices`, 맛집 이야기 `/stories`, 서비스 소개 `/about`, 이용 안내 `/guide`, 고객센터 `/support`, 운영 정책·사진 출처 `/policy`. 글은 `src/main/resources/content/`의 JSON 파일이며 DB 테이블이 아닙니다. 맛집 상세는 카카오 장소 ID가 있으면 카카오맵 링크를 보여 줍니다.

## 필수 기능

| ID | 기능 | 요약 |
|----|------|------|
| F1-01 | 회원 | 회원가입, 이메일 로그인, 로그아웃, 화면 세션 인증과 API JWT 인증(Refresh Token 로테이션), Google 로그인, 기존 계정에 Google 계정 직접 연동 |
| F1-02 | 맛집 | 맛집 등록·수정·삭제, 목록, 카테고리, 검색 |
| F1-03 | 이미지 | 맛집 이미지 AWS S3 업로드 |
| F1-04 | 리뷰 | 리뷰 작성·삭제, 평점(1~5), 평균 평점 |
| F1-05 | AI 리뷰 요약 | 리뷰 3개 이상일 때 AI 요약 생성 및 DB 캐싱 |
| F1-06 | 찜 | 찜하기/찜 취소, 내 찜 목록 |
| F1-07 | AI 맛집 추천 | DB에 등록된 맛집만 대상으로 AI 추천 |
| F1-08 | 메인 페이지 | 카테고리, 최신 맛집 |
| F1-09 | 관리자 | 전체 맛집·리뷰 관리, 회원 조회, 관리자 대시보드, S3 삭제 재시도 (`ADMIN` 권한) |

기능 상세는 [docs/FUNCTION_SPEC.md](docs/FUNCTION_SPEC.md)에 있습니다.

## 기술 스택 (고정)

| 구분 | 기술 |
|------|------|
| Language | Java 21 |
| Framework | Spring Boot 3.x, Spring Security, Spring Data JPA, Spring AI 1.1.x |
| AI | Spring AI OpenAI 스타터 + OpenRouter 무료 모델 (OpenAI 호환 API). AI 리뷰 요약(F1-05)과 AI 맛집 추천(F1-07)에 적용했습니다. 채팅만 쓰고 자동 재시도는 하지 않습니다 |
| 인증 | 화면: Spring Security 세션 / API: JWT (Refresh Token 로테이션) / Google 로그인 (OAuth2) |
| View | Thymeleaf, Bootstrap 5 |
| Database | MySQL 8 (개발은 개발 PC에 직접 설치, 운영은 AWS EC2 내부 설치, RDS 미사용) |
| Infra | AWS EC2 (Ubuntu, MySQL 포함), AWS S3 |
| CI/CD | GitHub Actions |
| Build | Gradle (`./gradlew bootJar`) |
| 개발 도구 | IntelliJ IDEA, Git, GitHub, Postman, MySQL Workbench |

기술 스택은 고정입니다. 바꿔야 할 이유가 생기면 [docs/DEVELOPMENT_RULES.md](docs/DEVELOPMENT_RULES.md)의 설계 변경 절차를 따릅니다.

## 문서 목록

| 문서 | 내용 |
|------|------|
| [docs/PROJECT_OVERVIEW.md](docs/PROJECT_OVERVIEW.md) | 프로젝트 목표, 범위, 사용자, 아키텍처 |
| [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) | 기능·비기능 요구사항 |
| [docs/FUNCTION_SPEC.md](docs/FUNCTION_SPEC.md) | 기능별 상세 명세(화면, 처리 흐름, 예외) |
| [docs/DATABASE_ERD.md](docs/DATABASE_ERD.md) | ERD, 테이블 정의, 제약 조건 |
| [docs/API_SPEC.md](docs/API_SPEC.md) | REST API 및 화면 URL 명세 |
| [docs/DEVELOPMENT_RULES.md](docs/DEVELOPMENT_RULES.md) | 개발 규칙, 브랜치·커밋 규칙, 보안 규칙 |
| [docs/PROGRESS.md](docs/PROGRESS.md) | 개발 진행 상황 기록 |
| [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) | 운영 배포 가이드(EC2, EBS, MySQL, 백업·복구, GitHub Actions, 롤백). 파일은 `deploy/`와 `.github/workflows/deploy.yml` |

## 환경 변수

보안 정보는 코드나 저장소에 넣지 않고 환경 변수로 주입합니다. 전체 목록은 [docs/DEVELOPMENT_RULES.md](docs/DEVELOPMENT_RULES.md#5-보안-규칙)에 있습니다. 현재 애플리케이션이 실제로 읽는 변수는 DB 3개, JWT 3개(`JWT_SECRET`과 만료 시간 2개), `AUTH_RATE_LIMIT_HMAC_SECRET`, Google 2개(`GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`), S3 2개(`AWS_REGION`, `AWS_S3_BUCKET`), OpenRouter 2개(`OPENROUTER_API_KEY`, `OPENROUTER_MODEL`)입니다. `DB_PASSWORD`, `JWT_SECRET`, `AUTH_RATE_LIMIT_HMAC_SECRET`이 없으면 기동하지 않습니다. Google 두 값은 함께 설정해야 하며, 한쪽만 있으면 기동하지 않고, 둘 다 없으면 local에서 Google 로그인만 꺼집니다.

```
DB_URL, DB_USERNAME, DB_PASSWORD
JWT_SECRET, JWT_ACCESS_TOKEN_EXPIRY_SECONDS, JWT_REFRESH_TOKEN_EXPIRY_SECONDS
AUTH_RATE_LIMIT_HMAC_SECRET
GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET
AWS_REGION, AWS_S3_BUCKET
OPENROUTER_API_KEY, OPENROUTER_MODEL
SITE_CONTACT_EMAIL (선택, 고객센터 화면의 문의 메일. 없으면 문의 안내 상자를 숨김)
```

`AWS_REGION`, `AWS_S3_BUCKET`은 S3 이미지 저장소 설정입니다. 둘 중 하나라도 없으면 이미지 업로드와 삭제는 502 `STORAGE_ERROR`로 실패합니다. 자격 증명은 AWS 기본 체인(환경 변수 또는 EC2 인스턴스 역할)을 쓰며 저장소에 두지 않습니다. `OPENROUTER_API_KEY`, `OPENROUTER_MODEL`은 F1-05 AI 리뷰 요약의 실행 설정입니다. 애플리케이션은 Spring AI OpenAI 스타터를 통해 두 값을 읽습니다. 두 값이 모두 설정되면 OpenRouter AI 요약 호출에 사용됩니다. 하나라도 없으면 외부 호출 없이 요약 응답을 `UNAVAILABLE`로 처리하며, 애플리케이션 기동은 실패하지 않습니다.

## 실행 방법

### 준비물

- Java 21
- MySQL 8 (로컬 개발용)

### 1. 로컬 데이터베이스 준비

```bash
mysql -u root -p -e "CREATE DATABASE busan_local_food CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; CREATE USER 'busan'@'localhost' IDENTIFIED BY '<비밀번호>'; GRANT ALL PRIVILEGES ON busan_local_food.* TO 'busan'@'localhost';"
```

### 2. 환경변수 설정

비밀번호는 코드나 Git에 넣지 않고 환경변수로만 지정합니다. 로컬 프로필은 `DB_URL`(기본값 `jdbc:mysql://localhost:3306/busan_local_food`)과 `DB_USERNAME`(기본값 `busan`)에 기본값을 두므로 `DB_PASSWORD`만 지정하면 됩니다.

```bash
export DB_PASSWORD='<비밀번호>'
```

JWT 서명 키도 필요합니다. Base64로 인코딩한 32바이트 이상의 값이며, 없거나 형식이 잘못되면 기동이 실패합니다. 아래 명령으로 만든 값을 환경변수로만 지정하고 저장소에 넣지 않습니다.

```bash
export JWT_SECRET="$(openssl rand -base64 32)"
```

키를 바꾸면 이미 발급된 Access Token은 무효가 됩니다.

요청 제한의 HMAC 키도 같은 방식으로 필요합니다. `JWT_SECRET`과 달라야 하며, 같으면 기동이 실패합니다. 키를 바꾸는 절차는 [개발 규칙 5.8](docs/DEVELOPMENT_RULES.md)을 따릅니다.

```bash
export AUTH_RATE_LIMIT_HMAC_SECRET="$(openssl rand -base64 32)"
```

`JWT_ACCESS_TOKEN_EXPIRY_SECONDS`(기본 1800)와 `JWT_REFRESH_TOKEN_EXPIRY_SECONDS`(기본 1209600)는 선택입니다.

시간대는 애플리케이션이 `Asia/Seoul`로 고정합니다. `DB_URL`에 다른 시간대 옵션을 넣지 않습니다 ([개발 규칙 5.10](docs/DEVELOPMENT_RULES.md)).

### 2-1. 테이블 생성 (수동 SQL)

애플리케이션은 테이블을 만들지 않습니다. `db/manual/`의 SQL을 번호 순서대로 한 번씩 직접 실행합니다. 각 파일 머리말의 적용 전 확인 사항을 먼저 읽으세요.

```bash
mysql -u busan -p busan_local_food < db/manual/001_create_member_refresh_token.sql
```

```bash
mysql -u busan -p busan_local_food < db/manual/002_add_refresh_token_family_id.sql
```

```bash
mysql -u busan -p busan_local_food < db/manual/003_create_auth_rate_limit_tables.sql
```

```bash
mysql --default-character-set=utf8mb4 -u busan -p busan_local_food < db/manual/004_create_category_and_restaurant.sql
```

```bash
mysql --default-character-set=utf8mb4 -u busan -p busan_local_food < db/manual/005_create_restaurant_image_and_storage_delete_task.sql
```

```bash
mysql --default-character-set=utf8mb4 -u busan -p busan_local_food < db/manual/006_create_review.sql
```

```bash
mysql --default-character-set=utf8mb4 -u busan -p busan_local_food < db/manual/007_create_ai_review_summary.sql
```

```bash
mysql --default-character-set=utf8mb4 -u busan -p busan_local_food < db/manual/008_create_favorite.sql
```

```bash
mysql --default-character-set=utf8mb4 -u busan -p busan_local_food < db/manual/009_add_restaurant_kakao_place_id.sql
```

부산 맛집 초기 데이터 128곳(010)은 작성자로 관리자(없으면 가장 먼저 가입한 회원)를 쓰므로 회원이 한 명 이상 있어야 합니다. 여러 번 실행해도 행이 늘지 않습니다.

```bash
mysql --default-character-set=utf8mb4 -u busan -p busan_local_food < db/manual/010_seed_busan_restaurants.sql
```

로컬에서 리뷰·찜·AI 요약·관리자 화면까지 시연하려면 010보다 먼저 시연 데이터를 넣습니다. 시연 회원 7명(비밀번호 `hankki-demo-2026`, 관리자 `admin@example.com`)과 실존하지 않는 가상 가게 3곳, 그 가게의 리뷰·찜이 들어갑니다. 세션 변수를 켜야만 들어가며 운영 DB에서는 실행하지 않습니다.

```bash
mysql --default-character-set=utf8mb4 -u busan -p busan_local_food -e "SET @hankki_local_demo = 1; source db/demo/local_demo_data.sql;"
```

004는 카테고리 시드(한글)를 넣으므로 반드시 `--default-character-set=utf8mb4`로 실행합니다. 파일 안의 `SET NAMES utf8mb4;`는 이 옵션을 대신하지 않습니다. 빠뜨리면 한글 시드가 깨진 채 저장됩니다.

### 3. 실행

```bash
./gradlew bootRun
```

브라우저에서 http://localhost:8080/ 에 접속합니다.

### 4. 테스트와 실행 가능한 JAR 빌드

```bash
./gradlew clean test
./gradlew bootJar
```

DB 연동 테스트는 기본으로 건너뜁니다. 실행하려면 개발 DB와 분리된 테스트 전용 데이터베이스를 준비합니다.

1. 빈 테스트 DB를 만들고 SQL을 번호 순서대로 한 번씩 적용합니다. 순서는 001 → 002 → 003 → 004 → 005 → 006 → 007 → 008 → 009입니다. 010(초기 맛집 데이터)은 테스트 DB에 넣지 않습니다. `SeedSqlDbTest`가 실행하고 지웁니다. 004는 한글 카테고리 시드를 넣으므로 반드시 `--default-character-set=utf8mb4`를 붙입니다.

```bash
mysql -u <사용자> -p <테스트 DB 이름> < db/manual/001_create_member_refresh_token.sql
mysql -u <사용자> -p <테스트 DB 이름> < db/manual/002_add_refresh_token_family_id.sql
mysql -u <사용자> -p <테스트 DB 이름> < db/manual/003_create_auth_rate_limit_tables.sql
mysql --default-character-set=utf8mb4 -u <사용자> -p <테스트 DB 이름> < db/manual/004_create_category_and_restaurant.sql
mysql --default-character-set=utf8mb4 -u <사용자> -p <테스트 DB 이름> < db/manual/005_create_restaurant_image_and_storage_delete_task.sql
mysql --default-character-set=utf8mb4 -u <사용자> -p <테스트 DB 이름> < db/manual/006_create_review.sql
mysql --default-character-set=utf8mb4 -u <사용자> -p <테스트 DB 이름> < db/manual/007_create_ai_review_summary.sql
mysql --default-character-set=utf8mb4 -u <사용자> -p <테스트 DB 이름> < db/manual/008_create_favorite.sql
mysql --default-character-set=utf8mb4 -u <사용자> -p <테스트 DB 이름> < db/manual/009_add_restaurant_kakao_place_id.sql
```

DB 연동 테스트는 준비 단계에서 테이블 행을 지우므로 반드시 테스트 전용 DB를 씁니다. `TestDatabaseGuard`가 `TEST_DB_URL`을 설정했을 때 아래를 모두 확인하고, 하나라도 어긋나면 테스트를 시작하지 않고 실패합니다. `TEST_DB_URL`이 없으면 DB 테스트는 건너뛰고 아무 데이터도 건드리지 않습니다.

1. `TEST_DB_ALLOW_DESTRUCTIVE`가 정확히 `true`여야 합니다(없거나 `false`, `TRUE`, `yes`는 차단). 이 값은 "테스트 DB를 지워도 된다"는 명시적 허용입니다.
2. 호스트는 `localhost`, `127.0.0.1`, `[::1]` 중 하나여야 합니다. 다른 호스트나 여러 호스트 목록은 차단합니다.
3. 데이터베이스 이름은 경로에 하나만 있어야 하고 `test`를 포함해야 합니다.
4. 이름에 `prod`, `production`, `demo`, `live`, `staging`, `backup`이 있으면 `test`가 있어도 차단합니다(예: `busan_demo`, `busan_prod_test`).

`SeedSqlDbTest`는 예외적으로 자기가 만든 행만 지웁니다. 나머지 DB 테스트는 테이블 행을 지우므로, 테스트 DB에 시연용이나 보존할 데이터를 넣지 마세요.

2. 아래 환경 변수를 지정합니다. `TEST_DB_URL`에는 `characterEncoding=UTF-8`을 빼지 마세요. 빠지면 한글 DB 테스트가 실패합니다.

```bash
export TEST_DB_URL='jdbc:mysql://localhost:3306/<테스트 DB 이름>?characterEncoding=UTF-8&useSSL=false&allowPublicKeyRetrieval=true'
```

```bash
export TEST_DB_USERNAME='<사용자>'
```

```bash
export TEST_DB_PASSWORD='<비밀번호>'
```

```bash
export TEST_DB_ALLOW_DESTRUCTIVE='true'
```

JAR 실행에도 `DB_PASSWORD`, `JWT_SECRET` 등 같은 환경변수가 필요합니다.

```bash
java -jar build/libs/busan-local-food-0.0.1-SNAPSHOT.jar
```

### 5. 운영 실행 (EC2)

운영 배포 절차, 백업·복구, 롤백은 [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)를 봅니다. 이 절은 환경 변수의 개요입니다.

운영은 `prod` 프로필을 사용하고, 다음 일곱 환경 변수를 모두 서버 환경변수로 지정합니다. 기본값은 없습니다. `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `JWT_SECRET`, `AUTH_RATE_LIMIT_HMAC_SECRET`, `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`. `JWT_SECRET`과 `AUTH_RATE_LIMIT_HMAC_SECRET`은 서로 다른 값이어야 하며, 같으면 기동이 실패합니다. `GOOGLE_CLIENT_ID`와 `GOOGLE_CLIENT_SECRET`은 함께 설정해야 하며, 한쪽만 있거나 둘 다 없으면 기동이 실패합니다. Google Cloud Console의 OAuth 클라이언트에 승인된 리디렉션 URI `https://<운영 도메인>/login/oauth2/code/google`을 등록해야 합니다. 로그인 시작 경로는 `GET /oauth2/authorization/google`입니다.

```bash
SPRING_PROFILES_ACTIVE=prod DB_URL='<서버 내부 MySQL 접속 URL>' DB_USERNAME='<사용자>' DB_PASSWORD='<비밀번호>' JWT_SECRET='<Base64 서명 키>' AUTH_RATE_LIMIT_HMAC_SECRET='<Base64 요청 제한 키>' GOOGLE_CLIENT_ID='<Google 클라이언트 ID>' GOOGLE_CLIENT_SECRET='<Google 클라이언트 시크릿>' java -jar busan-local-food.jar
```

### 문제 해결

| 증상 | 확인할 것 |
|------|-----------|
| `필수 환경변수가 설정되지 않았습니다: DB_PASSWORD` | 누락된 환경변수를 지정합니다. 목록에 표시된 변수만 확인하면 됩니다. |
| `AUTH_RATE_LIMIT_HMAC_SECRET 환경 변수가 설정되지 않았습니다` 또는 `AUTH_RATE_LIMIT_HMAC_SECRET은 JWT_SECRET과 다른 값이어야 합니다` | 요청 제한용 키를 Base64 32바이트 이상으로 지정하고, `JWT_SECRET`과 다른 값인지 확인합니다. |
| `JWT_SECRET 환경 변수가 설정되지 않았습니다` 또는 `JWT_SECRET은 Base64 형식이어야 합니다` | `JWT_SECRET`에 Base64로 인코딩한 32바이트 이상의 값을 지정합니다 (위 2번 참조). |
| `운영 환경에서는 GOOGLE_CLIENT_ID와 GOOGLE_CLIENT_SECRET을 설정해야 합니다` 또는 `GOOGLE_CLIENT_ID와 GOOGLE_CLIENT_SECRET은 함께 설정해야 합니다` | 두 값을 Google OAuth 클라이언트의 값으로 함께 지정합니다. local에서 둘 다 비우면 Google 로그인만 꺼지고 기동은 됩니다. |
| `데이터베이스 연결 또는 초기화에 실패했습니다` | `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`가 맞는지, MySQL 8이 실행 중인지, 사용자에게 권한이 있는지 확인합니다. 실패 원인 메시지가 함께 출력됩니다. |

## 관리자 지정

관리자 권한은 화면이나 API로 바꿀 수 없습니다. 운영자가 MySQL에서 직접 지정합니다.

1. 관리자로 지정할 회원의 이메일을 확인합니다.
2. 아래 SQL을 실행합니다. `실제_관리자_이메일`을 확인한 이메일로 바꿉니다.
3. 변경된 행 수가 1인지 확인하고, `SELECT id, email, role FROM member WHERE email = '실제_관리자_이메일';`로 `role`이 `ADMIN`인지 조회합니다.
4. 역할은 해당 회원이 다음에 로그인하거나 토큰을 다시 받을 때 반영됩니다.

```sql
UPDATE member
SET role = 'ADMIN'
WHERE email = '실제_관리자_이메일'
  AND role = 'USER';
```

관리자 화면(`/admin`)은 `ADMIN` 권한이 있을 때만 열립니다. 일반 회원이 `/admin`에 접근하면 403입니다.
