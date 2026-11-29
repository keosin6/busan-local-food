# API 명세 (API_SPEC)

REST API와 Thymeleaf 화면 URL을 정의합니다. 테이블 구조는 [DATABASE_ERD.md](DATABASE_ERD.md), 처리 규칙은 [FUNCTION_SPEC.md](FUNCTION_SPEC.md)를 따릅니다.

모든 API 항목은 다음 형식으로 표기합니다: 메서드·URL, 인증 필요 여부, 접근 가능 권한, 요청 데이터, 응답 데이터, 주요 오류 상황.

> **구현 상태:** 이 문서는 설계 명세입니다. 구현된 API가 아닙니다. 실제 구현 여부는 [PROGRESS.md](PROGRESS.md)에서 확인합니다.

## 1. 공통 규칙

- Base URL: `https://<도메인>` (로컬: `http://localhost:8080`)
- JSON API 경로 접두사: `/api`
- 화면 경로: 접두사 없음 (Thymeleaf 렌더링)
- 관리자 영역: 화면 `/admin/**`, API `/api/admin/**`
- 날짜·시간: ISO 8601, 시간대는 서버 기준 `Asia/Seoul` 로컬 시각 (`2026-11-06T10:00:00`)
- 인증 수단 (2026-11-10 확정): 화면은 Spring Security 세션(`JSESSIONID`), API(`/api/**`)는 JWT로 인증합니다. 두 수단은 서로 대체하지 않습니다 (DEVELOPMENT_RULES 5.7).
- API 인증: `access_token` 쿠키 또는 `Authorization: Bearer <accessToken>` 헤더
- OAuth2 임시 상태(`state`, Authorization Request)는 기존 HTTP 세션에 저장합니다. Google 로그인과 계정 연동 흐름에서만 사용하며, `/api/**` 요청 인증에는 사용하지 않습니다 (DEVELOPMENT_RULES 5.7.1).
- CSRF: 화면 세션 쿠키 기반 상태 변경 요청과 JWT 쿠키 기반 API 상태 변경 요청(POST, PUT, PATCH, DELETE)은 `XSRF-TOKEN` 쿠키 값을 `X-XSRF-TOKEN` 헤더로 함께 보냅니다. `Authorization` 스킴이 `Bearer`인 상태 변경 요청만 CSRF 헤더를 요구하지 않습니다. Basic 등 다른 스킴의 상태 변경 요청은 CSRF 검사를 받습니다.
- 권한 표기:
  - `누구나`: 인증 없이 접근 가능
  - `회원`: 로그인한 회원(`USER` 또는 `ADMIN`)
  - `작성자`: 해당 리소스를 만든 회원 본인
  - `ADMIN`: 관리자(`role = ADMIN`)만 접근 가능. 서버에서 요청마다 검증합니다 (FR-09-08).

### 1.1 쿠키 명세

| 쿠키 | 내용 | HttpOnly | SameSite | Secure | Path | 만료 |
|------|------|----------|----------|--------|------|------|
| `JSESSIONID` | 화면 로그인 세션 (Spring Security 세션) | 예 | Lax | 운영만 | `/` | 세션 만료 또는 로그아웃까지 (만료 값은 구현 단계 설정) |
| `access_token` | API 인증용 Access Token(JWT) | 예 | Lax | 운영만 | `/api` | 30분 |
| `refresh_token` | Refresh Token 원문 | 예 | Lax | 운영만 | `/api/auth` | 14일 |
| `XSRF-TOKEN` | CSRF 토큰 | 아니오 (JS가 헤더에 실어야 함) | Lax | 운영만 | `/` | 세션 |
| 별도 쿠키 없음 | OAuth2 임시 상태는 HTTP 세션(`JSESSIONID`)에 저장 | - | - | - | - | 세션과 같음 |

- `access_token`의 Path는 `/api`로 제한합니다. API 요청에서만 전송됩니다. 화면 요청은 `JSESSIONID`로 인증합니다.
- 구현 상태 (PR #19, `main` 병합 완료, merge commit `dd147e3f595825047d017ddcbb20df95f55ec40f`): API 체인(`/api/**`, `@Order(1)`, `STATELESS`)은 `Authorization: Bearer` 헤더 또는 `access_token` 쿠키의 JWT를 인증 근거로 씁니다. Bearer 헤더가 있으면 쿠키는 보지 않으며, 잘못된 Bearer 헤더는 쿠키로 대체하지 않고 401입니다. CSRF는 `Authorization: Bearer` 스킴의 상태 변경 요청에만 면제하며, 그 밖(쿠키 인증, Basic 등 다른 스킴, 헤더 없는 익명 요청)은 검증합니다. Bearer 면제는 토큰 값 검증과 별개이므로, 잘못된 Bearer는 CSRF 403이 아니라 인증 401입니다. 인증 실패는 401 `TOKEN_INVALID`입니다. 공개 경로는 2.1~2.4의 네 경로뿐입니다. API 응답에는 `XSRF-TOKEN` 쿠키가 실립니다. API 인증 HTTP(2.1~2.4, 2.8)는 PR #23(merge commit `56faff2566743c89911d4d87407fff5ac6c1732e`, 6.18)으로 `main`에 병합 완료되었습니다. 화면 인증(회원가입·로그인·로그아웃, 2.9~2.11)은 PR #25(merge commit `d1b9e1d`, 6.19)로 `main`에 병합 완료되었습니다. 화면 로그아웃은 PR #26 보완(6.20)에 따라 같은 세션의 API 로그아웃 성공 뒤에만 허용되는 서버 측 일회성 승인을 확인합니다. 화면 세션(`JSESSIONID`)은 API 인증 수단으로 쓰이지 않고, API JWT는 화면 로그인 상태를 만들지 않습니다. Google OAuth2 로그인 시작·콜백과 신규 가입 닉네임 설정(2.5, 2.5.1)은 PR #28(merge commit `37df8e024ffea4065c6c1213265010527970dc48`, 6.21)로 `main`에 병합 완료되었습니다. Google 계정 연결·해제, 로컬 비밀번호 설정, `/mypage`, 화면용 429 안내 페이지는 PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다. `/mypage`(계정 관리), 맛집 등록·수정 화면, 찜 목록(`/favorites`)과 찜 제출 화면, AI 추천(`/recommend`) 화면은 화면 세션 인증으로 보호됩니다. 관리자 `/admin/**`(관리자 화면)는 F1-09에서 구현되어 ADMIN 권한으로 보호됩니다. 화면 체인(`@Order(2)`)은 세션 인증을 쓰며, 실제 화면 보호 정책이 적용되어 있습니다. 위의 보호 화면은 세션 인증으로 막고, 그 밖의 화면은 공개입니다. JWT 필터는 넣지 않습니다.
- `refresh_token`의 Path는 `/api/auth`로 제한합니다. 재발급과 API 로그아웃 요청에서만 전송됩니다. 화면 로그아웃(`/logout`)에는 전송되지 않습니다. 화면 로그아웃은 먼저 `POST /api/auth/logout`을 호출합니다 (T12, 2.11).
- 쿠키를 만료시킬 때는 발급 당시와 같은 Path와 Domain을 사용합니다.
- 만료 시간은 환경 변수 `JWT_ACCESS_TOKEN_EXPIRY_SECONDS`, `JWT_REFRESH_TOKEN_EXPIRY_SECONDS`를 따릅니다. 위 값은 기본값입니다.
- 모든 인증 쿠키는 `Domain`을 설정하지 않습니다.
- JWT 원문(Access Token, Refresh Token)은 JSON 응답 본문에 포함하지 않습니다. 쿠키로만 전달합니다.
- 쿠키 속성(`HttpOnly`, `SameSite=Lax`, 운영에서 `Secure`)과 Path는 이 표를 따릅니다. 요청 제한 응답(429)은 쿠키를 바꾸지 않습니다 (1.4).

### 1.2 공통 응답 형식

성공:
```json
{
  "success": true,
  "data": { },
  "timestamp": "2026-11-06T10:00:00"
}
```

실패:
```json
{
  "success": false,
  "error": { "code": "VALIDATION_FAILED", "message": "입력값을 확인해 주세요.", "details": [ { "field": "rating", "reason": "1 이상이어야 합니다." } ] },
  "timestamp": "2026-11-06T10:00:00"
}
```

목록 응답의 `data` 구조:
```json
{
  "content": [ ],
  "page": 0,
  "size": 12,
  "totalElements": 40,
  "totalPages": 4
}
```

브라우저 리다이렉트 방식의 Google 흐름은 JSON이 아니라 쿼리 파라미터 `error`로 실패 사유를 전달합니다 (2.5, 2.6 참조).

### 1.3 공통 오류 코드

| HTTP | code | 의미 |
|------|------|------|
| 400 | VALIDATION_FAILED | 일반 입력값 검증 실패. 회원가입·로그인 입력 오류는 아래 세부 코드를 사용한다. 잘못된 JSON, 알 수 없는 필드, 필드 타입 오류도 이 코드를 쓴다. 지원하지 않는 Content-Type은 415다 |
| 400 | EMAIL_REQUIRED | 이메일 미입력 (회원가입·로그인) |
| 400 | EMAIL_INVALID | 이메일 형식 또는 길이(255자) 오류 (회원가입·로그인) |
| 400 | NICKNAME_REQUIRED | 닉네임 미입력 (회원가입) |
| 400 | NICKNAME_INVALID | 닉네임 길이(2~20자) 또는 허용 문자(한글·영문·숫자) 오류 (회원가입) |
| 400 | PASSWORD_REQUIRED | 비밀번호 미입력. 회원가입과 로컬 비밀번호 설정에서는 비밀번호 또는 비밀번호 확인값 미입력도 포함. 로그인에서는 비밀번호 미입력만 해당 |
| 400 | PASSWORD_INVALID | 회원가입·로컬 비밀번호 설정: 비밀번호 정책 위반 또는 확인값 불일치. 로그인: 사용하지 않음 (로그인은 비밀번호 조합 규칙을 검증하지 않음) |
| 400 | CATEGORY_NOT_FOUND | 존재하지 않는 카테고리 |
| 400 | IMAGE_TYPE_NOT_ALLOWED | 허용되지 않은 이미지 형식 |
| 400 | IMAGE_TOO_LARGE | 이미지 크기 초과 |
| 400 | IMAGE_LIMIT_EXCEEDED | 맛집당 이미지 개수 초과 |
| 401 | INVALID_CREDENTIALS | 이메일 또는 비밀번호 불일치 (재인증 실패 포함) |
| 401 | TOKEN_INVALID | 토큰 없음, 만료, 폐기 또는 위조 |
| 429 | RATE_LIMITED | 요청 제한 초과. `Retry-After` 헤더에 재시도까지 남은 초를 담는다 (1.4) |
| 403 | FORBIDDEN | 권한 없음 (작성자 아님, 또는 ADMIN 아님) |
| 404 | MEMBER_NOT_FOUND | 회원 없음 |
| 404 | RESTAURANT_NOT_FOUND | 맛집 없음 |
| 404 | REVIEW_NOT_FOUND | 리뷰 없음 |
| 404 | FAVORITE_NOT_FOUND | 찜 없음 |
| 404 | GOOGLE_NOT_LINKED | 연동된 Google 계정 없음 (화면 해제 흐름에서는 `/mypage?error=google_not_linked`로 안내, 2.7) |
| 409 | EMAIL_DUPLICATED | 이메일 중복 |
| 409 | NICKNAME_DUPLICATED | 닉네임 중복 (`uk_member_nickname` 위반 포함) |
| 409 | REVIEW_ALREADY_EXISTS | 같은 맛집에 리뷰 중복 |
| 409 | FAVORITE_ALREADY_EXISTS | 찜 중복 |
| 409 | GOOGLE_ALREADY_LINKED | 이미 다른 회원에게 연결된 Google 계정 (FR-01-11) |
| 409 | LAST_LOGIN_METHOD | 남은 로그인 수단이 없어 Google 연동을 해제할 수 없음 (FR-01-13). 화면 해제 흐름에서는 `/mypage?error=password_required`로 안내 (2.7) |
| 502 | STORAGE_ERROR | S3 오류 (업로드 등 S3 호출이 필요한 요청 실패) |
| 409 | STORAGE_RETRY_RUNNING | S3 삭제 수동 재시도가 이미 진행 중 (F1-09) |
| 502 | AI_UNAVAILABLE | OpenRouter 호출 실패 또는 타임아웃 |
| 502 | AI_RESPONSE_INVALID | AI 응답 파싱 실패 |
| 500 | INTERNAL_ERROR | 서버 내부 오류 |

> S3 객체 삭제 실패는 오류 코드가 아닙니다. DB 삭제는 완료된 상태이므로 `200`과 함께 결과 필드(`storageDeleted`, `storageDeleteFailedCount`)로 알립니다 (FUNCTION_SPEC F1-02, F1-03).

---

### 1.4 요청 제한 (Rate Limit)

> **구현 상태 (2026-11-17, `main` 기준):** 서비스 계층과 HTTP 계층을 구분합니다.
>
> 서비스 계층 (`main` 병합 완료, PR #16):
> - 요청 제한 서비스 R1~R10: `member.ratelimit.AuthRateLimitService`. 로그인 두 제한과 자격 증명 확인, 회원가입, Google OAuth2, Refresh 계열 판정과 이벤트 기록.
> - Refresh 판정 연결: `RefreshTokenRateLimitGate`가 `RefreshRotationGate`를 구현합니다. 재사용 탐지 → 요청 제한 → 만료 → 회전 순서를 지킵니다. 제한 결과는 재시도 초(`RateLimited`)를 담습니다.
> - Refresh 잠금 재시도: 잠금 대기와 교착 상태는 `LockRetryTemplate`이 최대 3번 새 트랜잭션에서 다시 실행합니다. 한도를 넘으면 요청을 허용하지 않습니다(fail-closed).
> - 이벤트 정리: 생성 후 24시간 보존. 요청 시 정리와 주기 정리.
>
> HTTP 계층 (`main` 병합 완료: 공통 429와 회원가입 집계는 PR #17, 두 체인 연결은 PR #19, 로그인·재발급 HTTP 연결은 PR #23):
> - 공통 429: `RateLimitExceededException`을 `GlobalExceptionHandler`가 `429 RATE_LIMITED`로 바꿉니다. `Retry-After`에는 재시도까지 남은 초가 들어갑니다. 쿠키와 세션은 건드리지 않습니다. 본문에는 제한 기준, IP, 이메일, family_id가 없습니다.
> - 회원가입 집계: `SignupRateLimitFilter`가 `POST /signup`, `POST /api/auth/signup`을 집계합니다. 두 SecurityFilterChain(API 체인, 화면 체인) 모두에서 CSRF 검증 뒤, 본문 읽기와 파싱 이전에 실행됩니다. 집계 실패는 500 `INTERNAL_ERROR`로 fail-closed 합니다. 화면과 API 회원가입은 같은 IP 카운터를 씁니다.
>
> 로그인·재발급 HTTP 연결은 PR #23(merge commit `56faff2`, 6.18)으로 `main`에 병합 완료되었습니다 (2.2, 2.3).
>
> HTTP 계층 (남은 항목):
> - Google OAuth2 로그인 시작·콜백 집계: 구현 완료, `main` 병합 완료(PR #28, 6.21). 시작 1회, 콜백 1회를 같은 IP 카운터(15분 10회)로 센다. 초과하면 429와 `Retry-After`를 내고, 콜백에서는 해당 요청의 임시 상태만 지운다. 기존 세션과 JWT는 유지한다.
> - Google 계정 연동 시작(2.6)·연동 콜백(2.6.1)의 집계 연결: 구현 완료, PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다. 연동 시작 POST는 1회, 콜백은 1회 집계하며 같은 IP 카운터(15분 10회)를 씁니다. 초과하면 화면 429 안내를 보내고 OAuth2 임시 상태를 만들지 않습니다.
> - 화면 요청의 429: 화면 경로에서 발생한 제한은 안내 페이지 `/rate-limited`(상태 429, `Retry-After` 유지)로 보냅니다. 세션과 쿠키는 바꾸지 않으며 재로그인을 요구하지 않습니다. `/api/**`의 429 JSON 응답은 그대로입니다. 구현: PR #30(6.22, `main` 병합 완료, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`).
> - Google 신규 가입 닉네임 제출 집계: 구현 완료, `main` 병합 완료(PR #28, 6.21). `POST /signup/google/nickname`을 회원가입과 같은 카운터로 집계합니다.
> - 프런트엔드 T20 처리: 구현 완료, PR #33(merge commit `d861d808f930d42519bb717ef978804460c7f24e`, 6.25)으로 `main` 병합 완료. 429와 401을 구분하고, `Retry-After`로 재시도 가능한 시점을 안내하며, 자동 재요청은 하지 않습니다.
>
> **CSRF와 집계 순서 (2026-11-12 조사, 확정):** CSRF 필터는 DispatcherServlet과 사용자 정의 요청 제한 필터보다 먼저 실행됩니다. CSRF 검증에 실패한 요청(토큰 없음, 토큰 불일치)은 집계하지 않고 403으로 거부합니다. 회원가입 집계는 CSRF 검증 이후, JSON 본문 읽기 및 파싱 이전에 수행합니다. 영향 범위: 토큰 없는 대량 요청은 집계 없이 거부되어 DB 부하가 없습니다. 다만 `XSRF-TOKEN` 쿠키는 GET으로 누구나 받을 수 있으므로, 토큰을 받은 요청은 정상적으로 집계됩니다. CSRF 정책과 요청 제한 정책은 변경하지 않습니다.
>
> 모든 제한은 Rolling Window로 계산합니다. 즉 고정된 시간대가 아니라 "최근 N분(또는 N시간)"을 기준으로 셉니다. 초과한 요청은 HTTP `429`, 오류 코드 `RATE_LIMITED`로 응답하고 `Retry-After` 헤더에 재시도까지 남은 초를 담습니다. 제한 기준이나 내부 키 정보는 응답에 노출하지 않습니다.

| 구분 | 제한 기준 | 제한 초과 시점 | 적용 대상 |
|------|-----------|----------------|-----------|
| 로그인 이메일+IP | 최근 15분 실패 5회 | 6번째 요청부터 429 | 화면 `POST /login`, API `POST /api/auth/login` |
| 로그인 IP 보조 | 최근 15분 실패 20회 | 21번째 요청부터 429 | 같은 로그인 요청 |
| 회원가입 | IP별 최근 1시간 5회 | 6번째 요청부터 429 | 화면 `POST /signup`, API `POST /api/auth/signup`, Google 신규 가입 닉네임 제출 (2.5.1) |
| Refresh | Refresh Token 계열별 최근 1분 10회 | 11번째 요청부터 429 | `POST /api/auth/refresh` |
| Google OAuth2 | IP별 최근 15분 10회 | 11번째 요청부터 429 | `GET /oauth2/authorization/google` (로그인 시작), `POST /mypage/google/link` (연동 시작, 2.6), `GET /login/oauth2/code/google` (콜백, 로그인·연동 공통, 2.6.1) |

규칙:
- 로그인: 키는 정규화한 이메일과 클라이언트 IP의 조합입니다. 실패 5회까지는 `INVALID_CREDENTIALS`를 반환합니다. 6번째 요청부터는 비밀번호를 검증하지 않고 `429`를 반환합니다. IP 보조 제한은 실패 20회까지 `INVALID_CREDENTIALS`를 반환하고 21번째부터 `429`를 반환합니다. 두 제한을 함께 적용합니다.
- 로그인 성공 시 해당 이메일+IP 조합의 실패 기록을 즉시 초기화합니다.
- 회원가입 (T15 확정): 집계는 JSON 파싱과 DTO 검증 이전에 합니다. 잘못된 입력, JSON 파싱 실패, DTO 검증 실패, 지원하지 않는 Content-Type 요청도 모두 회원가입 요청으로 집계합니다. 요청 제한을 먼저 확인하고, 초과한 요청은 `429 RATE_LIMITED`로 응답하며 이벤트를 추가하지 않습니다. 정상 요청이 입력 검증에 실패하면 기존 검증 오류 응답을 유지합니다. 화면, API, Google 신규 가입 닉네임 제출은 같은 IP 카운터를 공유합니다.
  - 처리 순서 (2026-11-12 조사, 확정): 요청 제한은 필터 또는 이에 준하는 처리 계층에서 집계합니다. (1) CSRF 필터가 먼저 실행되며, CSRF 검증에 실패한 요청은 집계되지 않고 403으로 거부됩니다. (2) 회원가입 집계는 CSRF 검증 이후, JSON 본문 읽기와 파싱 이전에 수행합니다. (3) 집계 이후에 DTO 검증을 수행합니다. CSRF 정책과 요청 제한 정책은 변경하지 않습니다.
- Refresh (T17 확정): 해시로 DB를 조회합니다. 유효한 토큰의 계열을 확인할 수 있는 요청만 `family_id` 기준으로 제한합니다. 계열을 확인할 수 없는 요청(행 없음, 위조 등)에는 별도 IP 기반 제한을 추가하지 않습니다. 잘못된 토큰의 응답은 기존 인증 실패 정책(401)을 유지합니다. 처리 순서는 2.3을 따릅니다. 재사용이 확인되면 T7을 먼저 수행하여 해당 회원의 모든 활성 토큰을 폐기하고 커밋한 뒤 401을 반환합니다. Rate Limit이 이 재사용 탐지를 가리거나 우회하지 않습니다.
- Google OAuth2 (R1, R5, T18): 집계 단위는 사용자 시작 요청 1회 또는 콜백 요청 1회입니다.
  - 로그인 시작: `GET /oauth2/authorization/google` 1회.
  - 계정 연동 시작: `POST /mypage/google/link` 1회 (2.6).
  - 콜백: `GET /login/oauth2/code/google` 1회. 로그인 콜백과 계정 연동 콜백은 같은 엔드포인트이므로 같은 방식으로 1회 집계합니다.
  - 세 종류 모두 같은 IP 카운터(최근 15분 10회)를 공유합니다. 각 요청은 개별 이벤트로 저장하며 IP 식별자는 HMAC-SHA256 값입니다.
  - 요청 경계: 연동 시작 POST가 응답으로 보내는 Google 인증 페이지 `302`와 브라우저의 그 리다이렉트는 별도 요청으로 세지 않습니다. 서버 내부 전달이나 리다이렉트로 OAuth2 authorization endpoint가 다시 호출되더라도 같은 사용자 시작 요청의 일부로 보고 추가로 세지 않습니다.
  - 제한을 초과하면 시작 요청(POST와 GET)은 HTTP 429와 `Retry-After`를 반환하고 OAuth2 임시 상태를 만들지 않습니다. 콜백은 HTTP 429와 `Retry-After`를 반환하고 OAuth2 임시 상태만 정리합니다. 기존 화면 세션과 API JWT는 어느 경우에도 유지합니다. 초과 요청은 이벤트를 만들지 않습니다.
  - `state` 검증 등 기존 절차는 그대로 둡니다.
- 제한된 요청은 새 제한 이벤트를 만들지 않습니다.
- 429 응답의 화면과 클라이언트 처리 (T20 확정, 구현 완료: PR #33, merge commit `d861d808f930d42519bb717ef978804460c7f24e`, `main` 병합 완료, 6.25):
  - 429 응답에서는 `access_token`, `refresh_token` 쿠키를 만료시키거나 새로 설정하지 않습니다. 화면 세션과 JWT는 유지합니다.
  - `Retry-After` 값을 초 단위로 전달하고, 클라이언트는 해당 값을 이용해 재시도 가능한 시점을 안내합니다.
  - 자동 재요청은 하지 않으며, 사용자가 직접 다시 요청합니다.
  - Refresh API가 429를 반환해도 자동 로그아웃이나 재로그인을 수행하지 않습니다.
  - 응답별 처리: 401 `TOKEN_INVALID`는 기존 인증 실패와 재로그인 정책을 따릅니다. 403 CSRF 실패는 CSRF 오류 처리를 따릅니다. 429 `RATE_LIMITED`는 인증 상태와 JWT 쿠키를 유지하고 재시도 안내를 합니다. 200은 기존 처리를 유지합니다. Refresh 재사용 탐지로 전체 토큰이 폐기된 경우에는 T7에 따라 401을 반환하고 JWT 쿠키를 만료시킵니다.
  - 화면 경로도 같은 상태 코드(`429`)와 `Retry-After`를 사용합니다. 화면 표시 문구는 `app.js`가 만든 안내 한 줄입니다. "요청이 너무 많습니다. 약 N분 후에 다시 시도해 주세요."(60초 이상은 올림 분), 초 단위는 "약 N초 후에 다시 시도해 주세요.", `Retry-After`가 없거나 잘못되면 "잠시 후 다시 시도해 주세요."입니다. 안내는 닫을 수 있고, 자동 재요청은 하지 않습니다.
- 이 표에 없는 엔드포인트(예: 로그아웃)는 이번 정책의 제한 대상이 아닙니다.

개인정보와 저장 (R2, T16 확정):
- 이벤트 테이블에는 IP 기반 식별자를 HMAC-SHA256 값으로만 저장합니다. 적용 범위는 로그인 이메일+IP 조합, 로그인 IP 보조 제한, 회원가입 IP 제한, Google OAuth2 IP 제한입니다. 원문 이메일과 원문 IP는 이벤트 테이블에 저장하지 않습니다.
- HMAC 비밀키는 EC2 환경 변수로 주입하며 Git에 커밋하지 않습니다. 키 교체 절차는 DEVELOPMENT_RULES 5.8을 따릅니다.
- 클라이언트 IP 판별:
  1. 설정된 신뢰 프록시에서 전달한 `X-Forwarded-For` 값만 신뢰합니다. 신뢰 프록시 목록은 구현 단계에서 설정 값으로 지정합니다.
  2. 신뢰 프록시가 아닌 요청의 `X-Forwarded-For`는 신뢰하지 않으며 Remote Address를 사용합니다.
  3. 판별한 IP는 HMAC-SHA256으로 변환하여 저장과 조회 키로만 사용합니다. 일반 애플리케이션 로그에 원본 IP를 불필요하게 남기지 않습니다.

보존과 동시성 (R3, T18 확정, 설계안):
- 로그인, 회원가입, Refresh, Google OAuth2 이벤트는 모두 생성 시점으로부터 24시간 후 삭제합니다.
- 조회 범위를 벗어났다는 이유만으로 즉시 삭제하지 않습니다.
- 만료 이벤트 정리는 요청 시 정리와 Spring Scheduling 기반 주기적 정리를 병행합니다.
- 판단은 MySQL 행 잠금으로 같은 키의 요청을 직렬화하여 수행합니다. 단순 `COUNT` 후 `INSERT` 방식은 쓰지 않습니다. 자세한 구조는 DATABASE_ERD 2.10을 따릅니다.


### 1.5 Access Token(JWT) 규격 (Stage 2-3 구현 기준)

- 서명 알고리즘은 HS256으로 고정합니다. HS384, HS512, RS256, `none` 등 다른 알고리즘의 토큰은 모두 거부합니다.
- 발급자 `iss`는 `busan-local-food`이고, 대상 `aud`는 `busan-local-food-api`입니다.
- 클레임은 다음 여섯 개만 포함합니다.

| 클레임 | 값 |
|--------|----|
| `sub` | 회원 ID 문자열 (양의 정수, 선행 0 없음) |
| `iss` | `busan-local-food` |
| `aud` | `busan-local-food-api` |
| `iat` | 발급 시각 (초 단위) |
| `exp` | 만료 시각 (초 단위) |
| `role` | `USER` 또는 `ADMIN`. 발급 시점의 권한 |

- 이메일, 닉네임, 비밀번호, Refresh Token 원문과 해시, `family_id`는 토큰에 넣지 않습니다.
- 만료 시간은 기본 1800초(30분)이며 환경 변수 `JWT_ACCESS_TOKEN_EXPIRY_SECONDS`로 바꿉니다.
- 시계 오차는 60초로 고정합니다. 만료 검증과 미래 발급 시각 검증에 적용하며, 60초를 넘는 오차는 허용하지 않습니다.
- 서명 키는 환경 변수 `JWT_SECRET`에서 읽습니다. 값은 Base64로 인코딩한 것이며, 디코딩 후 32바이트 이상이어야 합니다. 값이 없거나 Base64 형식이 아니거나 길이가 부족하면 애플리케이션 기동이 실패합니다.
- 키를 교체하면 기존 Access Token은 무효화될 수 있습니다.
- 검증 실패 기준은 다음과 같습니다. 서명 위조와 변조, 알고리즘 불일치, 발급자 불일치, 대상 불일치, 만료(60초 초과), 미래 발급 시각(60초 초과), 필수 클레임 누락, `sub` 형식 오류, `role` 값 오류는 모두 검증 실패입니다.
- 검증 실패의 구체적인 원인은 외부 응답에 노출하지 않으며, 공통 인증 실패(401 `TOKEN_INVALID`)로 매핑합니다. 이 매핑은 인증 필터 단계에서 구현합니다.
- Access Token은 `access_token` 쿠키로만 전달합니다. JSON 응답 본문에는 포함하지 않습니다 (1.1절).
- 구현 상태 (2026-11-12, PR #19 병합 후 갱신): Access Token 발급·검증과 Refresh Token 발급·회전·재사용 탐지·로그아웃 폐기는 서비스 계층까지 구현되었습니다. API 인증 필터 연결과 API·화면 SecurityFilterChain 분리는 PR #19로 `main`에 병합 완료되었습니다. 2절의 API 인증 HTTP(로그인·재발급·로그아웃·내 정보)는 PR #23(merge commit `56faff2`)으로 `main`에 병합 완료되었습니다. 요청 제한은 서비스 계층(1.4), 회원가입 집계, 로그인·재발급 HTTP 연결까지 구현되었습니다. 화면 인증(회원가입·로그인·로그아웃)은 PR #25(`d1b9e1d`)로 `main`에 병합 완료되었습니다. Google 로그인 요청 제한(시작·콜백, IP별 15분 10회)과 닉네임 제출 요청 제한은 PR #28로 구현·병합되었습니다. `/mypage`, 화면용 429 안내 페이지, Google 계정 연결·해제, 로컬 비밀번호 설정은 PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다. `/mypage`(계정 관리), 맛집 등록·수정 화면, 찜 목록(`/favorites`)과 찜 제출 화면, AI 추천(`/recommend`) 화면은 Spring Security 세션 인증으로 보호되어 구현되었습니다. `/admin/**`(관리자 화면)는 F1-09에서 구현되었습니다.

## 2. 인증 API (F1-01)

2.1~2.8은 API 엔드포인트(JWT 인증)입니다. 2.9~2.11은 화면 폼 엔드포인트(Spring Security 세션 인증)입니다. 화면 로그인, 화면 회원가입, Google 로그인은 세션과 JWT를 함께 발급합니다. API 로그인과 API 회원가입은 JWT만 발급합니다 (FR-01-17, FR-01-18).

### 2.1 회원가입 (API)

- 구현 상태: `main` 병합 완료 (PR #23, merge commit `56faff2`, 6.18).

- 메서드·URL: `POST /api/auth/signup`
- 인증: 불필요
- 권한: 누구나
- 요청:
```json
{
  "email": "user@example.com",
  "password": "<8~20자, 영문·숫자·특수문자 각 1자 이상, 공백 불가>",
  "passwordConfirm": "<동일 값>",
  "nickname": "부산먹보"
}
```
- 응답 `201`: 가입 후 자동 로그인합니다. `access_token`, `refresh_token` 쿠키(JWT)만 설정합니다. Spring Security 세션은 만들지 않습니다. 화면 회원가입은 2.9를 사용합니다.
```json
{
  "success": true,
  "data": { "memberId": 1, "email": "user@example.com", "nickname": "부산먹보", "role": "USER" },
  "timestamp": "..."
}
```
- 주요 오류: 400 EMAIL_REQUIRED, 400 EMAIL_INVALID, 400 NICKNAME_REQUIRED, 400 NICKNAME_INVALID, 400 PASSWORD_REQUIRED, 400 PASSWORD_INVALID, 409 EMAIL_DUPLICATED, 409 NICKNAME_DUPLICATED, 429 RATE_LIMITED (1.4, 입력값 검증 실패도 계산). 세부 검증 규칙은 FUNCTION_SPEC F1-01 "회원가입·로그인 검증 규칙"을 따른다.

### 2.2 로그인 (API)

- 구현 상태: `main` 병합 완료 (PR #23, merge commit `56faff2`, 6.18).

- 메서드·URL: `POST /api/auth/login`
- 인증: 불필요
- 권한: 누구나
- 요청:
```json
{ "email": "user@example.com", "password": "<비밀번호>" }
```
- 응답 `200`: `access_token` 쿠키와 `refresh_token` 쿠키를 설정합니다 (1.1 참조). 본문:
```json
{
  "success": true,
  "data": { "memberId": 1, "nickname": "부산먹보", "role": "USER", "accessTokenExpiresIn": 1800 },
  "timestamp": "..."
}
```
- 처리: Refresh Token 원문은 쿠키로만 내려주고, DB `refresh_token`에는 SHA-256 해시를 저장합니다 (FR-01-05). Spring Security 세션은 만들지 않습니다. 화면 로그인은 2.10을 사용합니다.
- 주요 오류: 400 EMAIL_REQUIRED, 400 EMAIL_INVALID, 400 PASSWORD_REQUIRED (입력 누락·형식 오류에만 사용), 401 INVALID_CREDENTIALS, 429 RATE_LIMITED (1.4: 정규화 이메일+IP 실패 5회 뒤 6번째부터, IP 보조는 실패 20회 뒤 21번째부터). 미가입 이메일, 비밀번호 불일치, Google 전용 계정은 모두 같은 401 INVALID_CREDENTIALS로 응답한다.

### 2.3 Access Token 재발급 (Refresh Token 로테이션)

- 구현 상태: `main` 병합 완료 (PR #23, merge commit `56faff2`, 6.18).
- 프런트엔드 자동 갱신: `main` 병합 완료 (T13, PR #32, merge commit `31525ba`, 6.24). 화면 스크립트 `/js/api-client.js`가 보호된 API의 401에서 이 API를 한 번 호출하고, 성공하면 원래 요청을 한 번만 재시도합니다. 재발급 401은 `auth:reauth-required`, 네트워크·5xx·403은 `auth:refresh-failed` 이벤트로 알리며, 429는 인증 상태를 바꾸지 않고 `Retry-After`와 함께 호출자에게 돌려줍니다.

- 메서드·URL: `POST /api/auth/refresh`
- 인증: `refresh_token` 쿠키 필요 (Access Token은 불필요)
- 권한: 유효한 Refresh Token을 가진 회원
- 요청: 본문 없음. `refresh_token` 쿠키를 전송합니다.
- 계열: 모든 Refresh Token 행은 서버가 만든 UUID `family_id`를 가집니다. 회전할 때 같은 값을 유지하고, 새 기기 로그인에서는 새 값을 만듭니다 (FR-01-36, DATABASE_ERD 2.8). `family_id`는 가명 식별자이므로 응답 본문에 포함하지 않으며, 외부 노출을 막습니다 (DEVELOPMENT_RULES 5.3).
- 처리 (FR-01-06, FR-01-24, FR-01-30, T7 A안, T14 A안):
  1. 쿠키 원문의 SHA-256 해시로 `refresh_token` 행을 잠금 없이 조회하여 회원 ID와 `family_id`를 확인합니다. 행이 없으면 `401 TOKEN_INVALID`를 반환합니다. 어떤 행도 변경하지 않으며 제한 이벤트도 만들지 않습니다.
  2. 트랜잭션을 시작하고 회원 행을 잠금 조회합니다.
  3. 같은 트랜잭션에서 `refresh_token` 행을 다시 조회하여 아래 순서로 판정합니다.
     - 폐기된 행(`revoked_at`이 있음)이면 재사용입니다. 요청 제한 판정보다 먼저 처리합니다. 같은 회원의 `revoked_at`이 없는 모든 행에 `revoked_at`을 기록하고 커밋한 뒤 `401 TOKEN_INVALID`를 반환합니다. 429 때문에 이 처리가 생략되지 않습니다.
     - 폐기되지 않은 행이면 계열별 요청 제한(1.4)을 확인합니다. 같은 `family_id`의 최근 1분 요청이 10회 이미 있으면 `429 RATE_LIMITED`를 반환합니다. 이때 토큰과 이벤트를 변경하지 않습니다.
     - 제한을 통과한 요청은 `refresh_request_event`에 한 건을 기록합니다. 그다음 만료 여부를 확인합니다. 만료되었으면 `401 TOKEN_INVALID`를 반환하고 다른 행은 변경하지 않습니다.
     - 활성이고 만료되지 않았으면 정상 갱신입니다. 기존 행의 `revoked_at`을 기록하고, 같은 `family_id`로 새 행을 INSERT한 뒤 커밋합니다.
  4. 정상 갱신일 때만 새 `access_token`, `refresh_token` 쿠키를 설정합니다.
- 응답별 처리:

| 상황 | 응답 | 쿠키 처리 |
|------|------|-----------|
| 정상 갱신 | 200 | 새 `access_token`, `refresh_token` 발급 |
| 요청 제한 초과 | 429 `RATE_LIMITED` (`Retry-After`) | 기존 쿠키 유지 |
| 유효하지 않은 토큰 (행 없음, 위조) | 401 `TOKEN_INVALID` | 두 JWT 쿠키 만료 |
| 만료된 토큰 | 401 `TOKEN_INVALID` | 두 JWT 쿠키 만료 |
| 폐기된 토큰 재사용 | 401 `TOKEN_INVALID` (회원의 활성 토큰은 T7에 따라 커밋 후 모두 폐기) | 두 JWT 쿠키 만료 |

- 응답 `200`:
```json
{
  "success": true,
  "data": { "accessTokenExpiresIn": 1800 },
  "timestamp": "..."
}
```
- 재사용 탐지 응답 본문에는 재사용 여부나 토큰 정보를 넣지 않습니다.
- 응답 유실 시: 응답이 네트워크에서 유실되면 클라이언트는 새 쿠키를 받지 못합니다. 이후 이전 토큰을 제출하면 재사용으로 판정되어 재로그인이 필요할 수 있습니다. 이는 T14 A안이 수용한 한계입니다.
- 응답 보안: Refresh Token 원문과 해시는 응답 본문에 노출하지 않습니다. 쿠키 속성은 1.1절을 따르며 이 절에서 바꾸지 않습니다.
- 화면 세션(`JSESSIONID`)은 이 API로 재발급되지 않습니다.
- 화면의 자동 재발급과 재시도 규칙은 DEVELOPMENT_RULES 5.7.2 (T13 A안)를 따릅니다. 재발급이 429를 받으면 인증 상태와 쿠키를 유지하고 자동 로그아웃이나 재로그인을 하지 않습니다 (1.4, T20 확정).
- 동시 갱신 (T14 A안): 같은 브라우저의 여러 탭은 Web Locks API로 갱신을 직렬화하고, 잠금 안에서 `GET /api/auth/me`로 인증 상태를 확인한 뒤 필요할 때만 이 API를 호출합니다 (DEVELOPMENT_RULES 5.7.2). 서버는 회원 행 잠금으로 정상 갱신과 재사용 탐지를 같은 순서로 처리합니다 (DEVELOPMENT_RULES 5.7.4).
- 재사용 탐지는 DEVELOPMENT_RULES 5.7.4 (T7 A안)를 따릅니다. 폐기된 토큰이 재사용되면 해당 회원의 모든 활성 Refresh Token을 폐기합니다.
- 계열을 확인할 수 없는 요청에는 별도 IP 기반 제한을 추가하지 않으며, 기존 인증 실패 처리(401)를 따릅니다 (T17 확정, 1.4).
- 주요 오류: 401 TOKEN_INVALID (쿠키 없음, 만료, 폐기, 위조), 429 RATE_LIMITED

### 2.4 로그아웃 (API)

- 구현 상태: `main` 병합 완료 (PR #23, merge commit `56faff2`, 6.18).

- 메서드·URL: `POST /api/auth/logout`
- 인증: 불필요 (Access Token이 만료되었어도 로그아웃할 수 있어야 하므로 요구하지 않습니다)
- 권한: 누구나
- 요청: 본문 없음. `refresh_token` 쿠키가 있으면 해당 토큰을 폐기합니다.
- 처리: 회원 행을 먼저 잠근 뒤 해당 `refresh_token` 행의 `revoked_at`을 기록하고, `access_token`과 `refresh_token` 쿠키를 만료시킵니다 (FR-01-07). 잠금 순서는 재발급과 같습니다 (DEVELOPMENT_RULES 5.7.4).
- 응답 `200`:
```json
{ "success": true, "data": null, "timestamp": "..." }
```
- 쿠키가 없거나 이미 폐기된 토큰이어도 `200`을 반환합니다.
- 요청 제한 대상이 아닙니다 (1.4 표에 없음).
- 화면 세션을 종료하지 않습니다. 화면 로그아웃은 2.11을 사용합니다.

### 2.5 Google 로그인 (시작 및 콜백)

- 구현 상태: `main` 병합 완료 (PR #28, merge commit `37df8e024ffea4065c6c1213265010527970dc48`, 6.21). 로그인 시작·콜백·신규 가입 진입이 구현되어 있다. 계정 연동 콜백(2.6.1)은 PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다.
- 확정 경로: 시작 `GET /oauth2/authorization/google`, 콜백 `GET /login/oauth2/code/google`. 설정 `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`은 둘 다 있을 때만 켜진다(local에서 없으면 꺼짐, prod에서 없으면 기동 실패).
- 콜백 판정 순서: 프로필 값 확인(`sub`, `email`, 실패 시 `google_failed`) → `email_verified` 미검증 거부(`google_unverified`) → `google_sub`가 연결된 회원 로그인 → 같은 이메일의 기존 회원이 있으면 자동 연결 없이 안내(`email_account_exists`) → 신규 가입 진행. 정식 로그인이 아닌 결과에서는 콜백 전의 인증 상태를 복원해 기존 로그인 세션을 유지한다.
- 메서드·URL: `GET /oauth2/authorization/google` (시작), `GET /login/oauth2/code/google` (콜백)
- 인증: 불필요
- 권한: 누구나
- 요청: 브라우저 리다이렉트. Google 인증 페이지로 이동합니다.
- 콜백 처리 (FR-01-09, Q1):
  1. OAuth2 `state`를 검증합니다. 세션의 연동 진행 상태가 있으면 2.6.1 계정 연동 콜백 절차로, 없으면 아래 일반 로그인 절차로 처리합니다. `state`가 일치하지 않으면 로그인하지 않고 `/login?error=google_failed`로 이동합니다.
  2. Google 프로필의 `sub`와 `email`을 확인합니다. 값이 없거나 형식이 맞지 않으면 `/login?error=google_failed`로 리다이렉트합니다.
  3. `email_verified`가 아니면 로그인하지 않고 `/login?error=google_unverified`로 리다이렉트합니다. 이 검사는 4번의 연결 회원 조회보다 먼저 합니다. 연결된 회원이라도 미검증 이메일이면 거부합니다.
  4. `google_sub`가 같은 회원이 있으면 로그인합니다. Spring Security 화면 세션을 생성하고 JWT 쿠키(`access_token`, `refresh_token`)를 설정한 뒤 `/`로 리다이렉트합니다.
  5. 없고 같은 `email`의 기존 회원이 있으면 **자동 연결하지 않습니다.** `/login?error=email_account_exists`로 리다이렉트합니다. 화면에는 "기존 계정으로 로그인한 뒤 마이페이지에서 Google 계정을 연동해 주세요." 를 표시합니다.
  6. 연결된 회원도 없고 같은 이메일의 회원도 없으면 신규 가입으로 처리합니다. 이 단계에서는 회원을 만들지 않습니다. 신규 가입 진행 상태(Google `sub`, `email`, 흐름 = 신규 가입)를 세션 속성에 저장하고, 로그인 상태 없이 닉네임 설정 화면(`GET /signup/google/nickname`)으로 리다이렉트합니다. 화면 세션과 JWT는 발급하지 않습니다 (T3 A안, 2.5.1).
- 실패(Google 인증 오류 등): `/login?error=google_failed`로 리다이렉트합니다.
- 콜백 처리는 사용자 정의 `AuthenticationSuccessHandler`(성공)와 `AuthenticationFailureHandler`(실패)가 담당합니다. 세션의 연동 진행 상태가 없으면 위 일반 로그인 처리를 유지합니다 (DEVELOPMENT_RULES 5.7.1 Callback 핸들러 원칙).
- 발급: 성공하면 화면 세션과 JWT를 함께 발급합니다 (FR-01-17).
- 주요 오류(리다이렉트 쿼리): `email_account_exists`, `google_unverified`, `google_failed`
- 요청 제한 (1.4, R5, T18): 로그인 시작(GET), 연동 시작(POST, 2.6), 콜백(GET)은 Google OAuth2 IP 카운터(15분 10회)를 공유합니다. 초과하면 HTTP 429와 `Retry-After`를 반환하고 OAuth2 임시 상태만 정리합니다. 기존 세션과 JWT는 유지합니다. 요청 경계는 1.4를 따릅니다.

### 2.5.1 Google 신규 가입 닉네임 설정 (화면, T3 A안)

- 구현 상태: `main` 병합 완료 (PR #28, merge commit `37df8e024ffea4065c6c1213265010527970dc48`, 6.21).
- 확정 경로: `GET /signup/google/nickname`, `POST /signup/google/nickname`. 가입 진행 상태가 없으면 `/login`으로 간다. 제출은 회원가입 요청 제한(IP별 1시간 5회)을 회원가입과 같은 카운터로 먼저 집계한다.
- 메서드·URL: `GET /signup/google/nickname` (화면 표시), `POST /signup/google/nickname` (제출). 화면 경로이며 `/api/**`가 아닙니다.
- 인증: 불필요. 대신 OAuth2 임시 세션에 신규 가입 진행 상태가 있어야 합니다. 없으면 `/login`으로 이동합니다.
- 권한: Google 신규 가입을 진행 중인 사용자
- CSRF: 제출(POST)에 필요
- 요청: 폼 필드 `nickname` (닉네임 규칙은 FUNCTION_SPEC F1-01 참조)
- 처리:
  1. 가입 진행 상태를 확인합니다. 없으면 `/login`으로 이동합니다.
  2. 닉네임 규칙(길이, 허용 문자, 앞뒤 공백 제거)을 검증합니다. 실패하면 `/signup/google/nickname?error=validation_failed`로 이동합니다.
  3. 닉네임 중복을 검사합니다. 중복이면 `/signup/google/nickname?error=nickname_duplicated`로 이동합니다. 사전 검사 뒤 저장 시 UNIQUE 제약 위반이 나도 같은 결과입니다.
  3-1. 제출 중 같은 이메일의 회원이 이미 있으면(경쟁 포함) `/login?error=email_account_exists`로 이동하고 진행 상태를 지웁니다. 그 밖의 가입 실패는 `/login?error=google_failed`로 이동하고 진행 상태를 지웁니다. 검증 실패와 닉네임 중복은 진행 상태를 남겨 다시 입력하게 합니다.
  4. 회원을 생성합니다 (`role = USER`, `password_hash = NULL`, `google_sub = sub`).
  5. 화면 세션과 JWT 쿠키(`access_token`, `refresh_token`)를 발급하고, 가입 진행 상태를 제거합니다 (FR-01-17).
  6. `302` → `/`로 리다이렉트합니다.
- 닉네임 설정이 끝나기 전에는 회원을 만들지 않습니다. 흐름이 중단되면 가입 진행 상태만 제거하고, 회원은 만들지 않습니다.
- 주요 오류(리다이렉트 쿼리): `validation_failed`, `nickname_duplicated`.
- 요청 제한 (1.4): 닉네임 제출은 회원가입 요청으로 계산합니다 (IP별 1시간 5회). 초과하면 HTTP 429와 `Retry-After`를 반환하고 회원을 만들지 않습니다. `SignupRateLimitFilter`가 컨트롤러보다 먼저 요청을 제한하므로, 초과 요청은 컨트롤러가 실행되지 않습니다. 따라서 `GoogleSignupPending` 가입 진행 상태는 세션에 그대로 남으며, 제한이 풀리고 15분 TTL 안이면 같은 세션에서 다시 제출할 수 있습니다.
- 참고: `nickname`에는 `uk_member_nickname` UNIQUE 제약이 있습니다. 사전 검사 후 저장 시 위반이 나면 같은 `nickname_duplicated`로 처리합니다 (ERD 2.1, DEVELOPMENT_RULES 5.7.3, 6.4).

### 2.6 Google 계정 연동 시작 (화면, 세션 기반)

- 메서드·URL: `POST /mypage/google/link`. 화면 경로이며 `/api/**`가 아닙니다.
- 구현 상태: PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다. 구현 방식: 이 POST에서 Authorization Request를 만들어 HTTP 세션에 저장하고 Google 인증 페이지로 `302` 합니다. Spring의 GET 시작 경로(`/oauth2/authorization/google`)는 거치지 않으므로 이 POST만 요청 제한에 1회 집계됩니다. 리다이렉트 URI는 `/login/oauth2/code/google`입니다.
- 이미 Google 계정이 연결된 회원은 시작하지 않고 `/mypage?error=google_already_linked`로 이동합니다.
- 인증: 화면 세션 필요 (로그인된 회원). 세션이 없으면 `/login`으로 이동합니다.
- 권한: 로그인된 회원 본인. 세션의 회원만 연동을 시작할 수 있습니다.
- CSRF: 필요. 상태를 바꾸는 POST이므로 CSRF 토큰을 포함합니다.
- 요청: 본문 없음 (CSRF 토큰만).
- 처리 (FR-01-10, FR-01-12, FR-01-15, T11 A안):
  1. 세션에서 로그인 회원 ID를 확인합니다. 없으면 연동을 거부합니다.
  2. 세션에 연동 진행 상태(연동 대상 회원 ID, 흐름 종류 = 계정 연동)를 저장합니다. 남아 있던 일반 로그인 진행 상태는 제거합니다.
  3. Spring Security의 기본 OAuth2 Authorization Request 저장 방식(`HttpSessionOAuth2AuthorizationRequestRepository`)으로 `state`와 Authorization Request를 HTTP 세션에 저장합니다.
  4. Google 인증 페이지로 `302` 리다이렉트합니다.
- 응답: `302` → Google 인증 페이지.
- 기존 로그인 세션과 API JWT는 변경하지 않습니다. 재발급하거나 교체하지 않습니다.
- 주요 오류: 세션 없음 → `/login`으로 리다이렉트.
- 요청 제한 (1.4, R5): 연동 시작 POST는 Google OAuth2 IP 카운터(15분 10회)에 포함합니다. 이 POST는 1회로 집계하며, 이어지는 Google 인증 페이지 `302`는 별도 요청으로 세지 않습니다. 초과하면 HTTP 429와 `Retry-After`를 반환하고 OAuth2 임시 상태를 만들지 않으며, 기존 세션과 JWT는 유지합니다.

### 2.6.1 Google 계정 연동 콜백 (콜백 URL `/login/oauth2/code/google`)

Redirect URI는 하나를 사용합니다. 처리 경로는 세션의 연동 진행 상태로 나눕니다 (T11 A안, DEVELOPMENT_RULES 5.7.1).

구현 상태: PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다. 연동 진행 상태는 연동 시작 시점의 회원 ID와 state이며 15분 동안 유효합니다. 만료된 상태는 일반 로그인이 아니라 `/mypage?error=google_failed`로 처리합니다. 연동 모드의 성공 처리는 SecurityContext를 콜백 전 인증으로 되돌리고, 세션 ID를 바꾸는 세션 전략을 건너뛰며, Google 클라이언트 저장소 항목을 지웁니다.

1. OAuth2 `state`를 검증합니다. Spring Security의 기존 절차를 유지합니다. 실패하면 연동 임시 상태만 정리하고, 기존 로그인 상태와 JWT는 유지한 채 `/mypage?error=google_failed`로 이동합니다 (11번 원칙).
2. 세션의 연동 진행 상태를 확인합니다. 없으면 계정 연동이 아니므로 2.5의 일반 로그인 처리로 분기합니다.
3. 세션에 저장된 연동 대상 회원 ID를 확인합니다. 없거나 회원이 존재하지 않으면 거부합니다 (`google_failed`).
4. Google 인증 코드를 교환하고 Google 사용자 정보를 조회합니다.
5. Google `sub` 식별자를 확인합니다. `email_verified`가 아니면 `/mypage?error=google_unverified`로 이동합니다.
6. 해당 `google_sub`가 다른 회원에게 이미 연결되어 있으면 거부합니다 (`/mypage?error=google_already_linked`, 409 `GOOGLE_ALREADY_LINKED`에 해당).
7. 중복되지 않으면 연동 대상 회원의 `google_sub`를 저장합니다. `uk_member_google_sub` 제약이 중복 연결을 한 번 더 막습니다.
8. 연동 완료로 처리하고 `/mypage?google=linked`로 이동합니다. 이미 대상 회원에게 연결되어 있으면 변경 없이 같은 결과로 이동합니다.
9. 연동 진행 상태와 `state`를 세션에서 제거합니다. 성공과 실패 모두 수행합니다.
10. Callback 핸들러 원칙(DEVELOPMENT_RULES 5.7.1)을 따릅니다. 연동 모드의 성공 처리는 기존 로컬 회원의 인증 상태와 세션을 보존하며, 세션 ID를 바꾸지 않고, 쿠키를 다시 설정하지 않습니다. Google 인증 결과는 `member.google_sub` 연결에만 사용합니다.
11. 연동 모드의 실패(Google 인증 실패, `state` 검증 실패, 업무 검증 실패)는 사용자 정의 실패 처리에서 연동 임시 상태를 정리하고 기존 로그인 상태와 JWT를 유지한 채 `/mypage?error=...`로 이동합니다.

계정 식별과 보호 규칙:
- 연동 대상 회원은 연동 시작 시점의 로그인 세션에 저장된 회원 ID입니다. Google 이메일이나 Callback에서 새로 만든 인증 주체로 판단하지 않습니다.
- Google 이메일이 기존 회원과 같다는 이유만으로 자동 연결하지 않습니다.
- 기존 로그인 세션을 무효화하거나 새 Google 인증 주체로 대체하지 않습니다.
- API JWT를 재발급하거나 교체하지 않습니다. 일반 로그인 성공 처리(세션 발급, JWT 발급)를 실행하지 않습니다.
- 실패하면 기존 세션과 JWT를 변경하지 않고, 임시 상태만 정리합니다.
- 주요 오류(리다이렉트 쿼리): `google_failed`, `google_unverified`, `google_already_linked`.
- 요청 제한 (1.4): 계정 연동 콜백은 Google OAuth2 카운터를 공유합니다. 초과하면 HTTP 429를 반환하고, 연동 임시 상태만 정리하며 기존 로그인 세션과 JWT는 유지합니다.

### 2.7 Google 계정 연동 해제 (화면, 세션 기반, T8 A안)

- 메서드·URL: `POST /mypage/google/unlink`. 화면 경로이며 `/api/**`가 아닙니다. API 엔드포인트로 제공하지 않습니다.
- 구현 상태: PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다.
- 인증: 화면 세션 필요 (로그인된 회원). 세션이 없으면 `/login`으로 이동합니다.
- 권한: 로그인된 회원 본인
- CSRF: 필요
- 요청: 폼 필드 `password` (현재 비밀번호)
- 처리 (FR-01-12, FR-01-13, T8 A안):
  1. 세션에서 로그인 회원을 확인합니다.
  2. 연동된 Google 계정이 없으면 해제하지 않고 `/mypage?error=google_not_linked`로 이동합니다.
  3. 회원에게 비밀번호(`password_hash`)가 없으면 Google 전용 계정입니다. 해제하면 로그인 수단이 없어지므로 해제하지 않고 `/mypage?error=password_required`로 이동합니다. 2.7.1로 먼저 로컬 비밀번호를 설정하도록 안내합니다.
  4. 입력한 비밀번호가 `password_hash`와 BCrypt로 일치하지 않으면 해제하지 않고 `/mypage?error=invalid_credentials`로 이동합니다.
  5. 검증이 끝나면 `member.google_sub = NULL`로 저장하고 `/mypage?google=unlinked`로 이동합니다.
- 주요 오류(리다이렉트 쿼리): `google_not_linked`, `password_required`, `invalid_credentials`.

### 2.7.1 로컬 비밀번호 설정 (화면, Google 전용 회원, FR-01-22)

- 메서드·URL: `GET /mypage/password` (화면 표시), `POST /mypage/password` (제출).
- 구현 상태: PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다. 이미 비밀번호가 있는 회원이 `GET`으로 들어오면 `/mypage?error=password_already_set`로 이동합니다. 동시 제출은 회원 행 잠금으로 직렬화되며, 두 번째 요청은 `password_already_set`이 됩니다.
- 인증: 화면 세션 필요 (로그인된 회원)
- 권한: 회원 본인. `password_hash`가 없는 회원만 설정할 수 있습니다.
- CSRF: 제출(POST)에 필요
- 요청: 폼 필드 `password`, `passwordConfirm`. 비밀번호 규칙은 회원가입과 같다 (8~20자, 영문·숫자·특수문자 각 1자 이상, 공백 불가, 두 값 일치).
- 처리:
  1. 세션에서 회원을 확인합니다.
  2. `password_hash`가 이미 있으면 `/mypage?error=password_already_set`으로 이동합니다. 비밀번호 변경은 이번 명세 범위가 아닙니다.
  3. 검증에 실패하면 `/mypage/password?error=validation_failed`로 이동합니다.
  4. 비밀번호를 BCrypt로 해시하여 `password_hash`에 저장합니다 (FR-01-02).
  5. `/mypage?password=set`으로 이동합니다. 이후 2.7의 연동 해제를 할 수 있습니다.
- 소셜 계정 자동 연결이나 별도 인증 방식을 추가하지 않습니다.

### 2.8 내 정보 조회

- 구현 상태: `main` 병합 완료 (PR #23, merge commit `56faff2`, 6.18).

- 메서드·URL: `GET /api/auth/me`
- 인증: 필요 (`access_token`, API 인증)
- 권한: 회원 본인
- 요청: 없음
- 응답 `200`:
```json
{
  "success": true,
  "data": { "memberId": 1, "email": "user@example.com", "nickname": "부산먹보", "role": "USER", "googleLinked": false, "hasPassword": true },
  "timestamp": "..."
}
```
- 주요 오류: 401 TOKEN_INVALID

> **화면 오류 식별자 (2.9, 2.10 공통)**
>
> 화면 폼의 실패는 JSON이 아니라 리다이렉트로 알린다. 쿼리 `error` 값은 화면 메시지 식별자이며, JSON API의 `error.code`와 다른 체계다. 민감한 입력값(이메일, 비밀번호)은 리다이렉트 주소에 넣지 않는다.
>
> | 경로 | 상황 | 응답 |
> |---|---|---|
> | `POST /signup` | 입력값 검증 실패 | `302 /signup?error=validation_failed` |
> | `POST /signup` | 이메일 중복 | `302 /signup?error=email_duplicated` |
> | `POST /signup` | 닉네임 중복 | `302 /signup?error=nickname_duplicated` |
> | `POST /signup` | 요청 제한 초과 | `429`, `Retry-After`. 회원 미생성 |
> | `POST /login` | 입력값 검증 실패 | `302 /login?error=validation_failed` |
> | `POST /login` | 인증 실패(미가입, 비밀번호 불일치, Google 전용 계정) | `302 /login?error=invalid_credentials` |
> | `POST /login` | 요청 제한 초과 | `429`, `Retry-After`. 세션·쿠키 미변경 |
>
> 입력값 검증 실패와 인증 실패는 구분한다. 인증 실패는 외부에서 미가입, 불일치, Google 전용을 구분하지 않는다. 429 응답은 공통 JSON 오류 본문(`RATE_LIMITED`)을 쓰며, 화면 안내 페이지는 아직 없다.

### 2.9 회원가입 (화면)

- 구현 상태: `main` 병합 완료 (PR #25, merge commit `d1b9e1d`, 6.19). 보완 PR #26(6.20)의 서버 측 승인 내용을 포함합니다.
- 구현: `ScreenAuthController`가 처리한다. 가입과 토큰 발급은 `AuthApiService.signup`을 그대로 쓰고, 화면 세션은 `ScreenSession`이 만든다. 실패 값 `email_duplicated`, `nickname_duplicated`, `validation_failed`는 명세 값이다.
- 메서드·URL: `POST /signup` (화면 폼 제출)
- 인증: 불필요
- 권한: 누구나
- 요청: 폼 필드 `email`, `password`, `passwordConfirm`, `nickname`. CSRF 토큰 필요.
- 처리: 2.1과 같은 검증과 저장을 수행한 뒤 자동 로그인합니다. Spring Security 화면 세션을 생성하고 JWT 쿠키(`access_token`, `refresh_token`)를 발급합니다 (FR-01-17).
- 응답: 성공 `302` → `/`.
- 실패는 JSON이 아니라 리다이렉트로 응답합니다: `/signup?error=email_duplicated`, `/signup?error=nickname_duplicated`, `/signup?error=validation_failed`.
- 요청 제한 (1.4, T15 확정): JSON 파싱과 DTO 검증 이전에 회원가입 요청으로 집계합니다 (IP별 1시간 5회). 초과하면 HTTP 429와 `Retry-After`를 반환하고 회원을 만들지 않습니다. 화면 표시 문구는 구현 단계에서 작성합니다 (T20, 1.4).

### 2.10 로그인 (화면)

- 구현 상태: `main` 병합 완료 (PR #25, merge commit `d1b9e1d`, 6.19). 보완 PR #26(6.20)의 서버 측 승인 내용을 포함합니다.
- 구현: 경로와 결과는 위 명세와 같다. 다만 Spring Security `formLogin` 필터를 쓰지 않고 `ScreenAuthController`가 처리한다. 자격 증명과 제한 판정은 API 로그인과 같은 `AuthApiService.login`이다.
- 입력값 검증 실패: 로그인 입력 형식 오류(빈 값, 이메일 형식 오류)는 `302 /login?error=validation_failed`로 응답한다. 이 값은 위 "화면 오류 식별자" 표에 정식 명세로 추가되었다(6.20). 이 경우 제한 판정은 하지 않는다.
- 429: 화면 로그인의 제한 초과도 명세대로 HTTP 429와 `Retry-After`를 쓴다. 본문은 공통 JSON 오류(`RATE_LIMITED`)이며, 화면용 안내 페이지는 아직 없다. 쿠키와 세션은 바꾸지 않는다.
- 메서드·URL: `POST /login` (화면 로그인 폼 제출, `ScreenAuthController` 처리)
- 인증: 불필요
- 권한: 누구나
- 요청: 폼 필드 `email`, `password`. CSRF 토큰 필요.
- 처리: 자격 증명을 검증하고 Spring Security 세션을 생성합니다. 기본 세션 보호 정책(세션 ID 변경 등)을 적용합니다 (세부 값은 T11). 이어서 JWT Access Token과 Refresh Token을 발급하고, Refresh Token의 SHA-256 해시를 `refresh_token`에 저장합니다. 쿠키를 설정합니다 (FR-01-17).
- 응답: 성공 `302` → `/`.
- 실패: `302` → `/login?error=invalid_credentials`. Google 전용 계정도 같은 결과입니다.
- 요청 제한 (1.4): 정규화 이메일+IP 실패 5회 뒤 6번째 요청부터, IP 보조 제한은 실패 20회 뒤 21번째 요청부터 HTTP 429와 `Retry-After`를 반환합니다. 제한된 요청은 비밀번호를 검증하지 않습니다.

### 2.11 로그아웃 (화면)

- 구현 상태: `main` 병합 완료 (PR #25, merge commit `d1b9e1d`, 6.19). 보완 PR #26(6.20)의 서버 측 승인 내용을 포함합니다.
- 구현: `ScreenLogoutController`가 `POST /logout`을 처리한다. 기본 Spring LogoutFilter는 쓰지 않는다. 필터는 승인 검증 없이 세션을 끊기 때문이다. 세션이 없으면 `302 /login`, 승인이 유효하면 승인을 소비하고 SecurityContext를 지우고 세션을 무효화하고 `JSESSIONID`를 만료시킨 뒤 `302 /login`으로 보낸다. `refresh_token`과 `access_token` 쿠키는 이 경로에서 읽지도 지우지도 않는다.
- 서버 측 순서 보장 (T12, 6.20): 화면 로그아웃은 같은 세션에서 API 로그아웃이 성공했을 때만 허용된다.
  1. `POST /api/auth/logout`이 예외 없이 성공하면, 같은 요청의 **기존** 화면 세션(`getSession(false)`)에만 일회성 승인을 기록한다. 세션을 새로 만들지 않는다. API 체인은 여전히 STATELESS이며 이 속성을 인증에 쓰지 않는다.
  2. 승인 유효 기간은 120초다. 승인은 세션 속성이므로 다른 세션이나 브라우저에서는 쓸 수 없다. 로그인과 가입 성공 시 기존 세션을 버리므로 승인도 함께 사라진다.
  3. `POST /logout`은 CSRF 검증 뒤에 승인을 소비한다. 승인이 없거나, 만료되었거나, 이미 소비되었으면 `403`으로 거부하고 세션과 SecurityContext를 유지한다. 승인은 결과와 관계없이 제거된다.
  4. API 로그아웃이 실패하면 승인이 생기지 않는다. CSRF 실패로 화면 로그아웃이 거부되면 승인은 소비되지 않으므로, 승인 유효 기간 안에서는 다시 시도할 수 있다.
  5. 승인 유효 기간이 지나면 API 로그아웃부터 다시 해야 한다. 브라우저 스크립트 `static/js/logout.js`는 이 순서를 항상 지킨다.
- API 로그아웃이 실패하면 화면 세션을 끊지 않고 오류를 표시한다. 화면 로그아웃이 실패해도 API 토큰은 이미 폐기된 상태이며, 버튼을 다시 누르면 두 단계를 안전하게 반복한다.
- 메서드·URL: `POST /logout`
- 인증: 세션 (세션이 없어도 `/login`으로 이동)
- 권한: 누구나 (로그인 상태에서 사용)
- 요청: CSRF 토큰 필요. 본문 없음.
- 처리 (T12 A안, 순서 고정):
  1. 브라우저가 `POST /api/auth/logout`을 먼저 호출합니다 (2.4, `X-XSRF-TOKEN` 헤더 포함). 서버는 Refresh Token을 폐기하고 `access_token`, `refresh_token` 쿠키를 만료시킵니다.
  2. 1이 성공한 경우에만 브라우저가 `POST /logout`을 호출합니다.
  3. 서버는 Spring Security 세션을 무효화하고 SecurityContext를 제거하며 `JSESSIONID`를 만료시킵니다.
  4. 완료 후 `302` → `/login`
- 1이 실패하면 `POST /logout`을 호출하지 않습니다. 화면 세션을 종료하지 않고 재시도를 안내합니다.
- 1이 성공하고 2가 실패하면 API 토큰은 이미 폐기된 상태입니다. 화면 로그아웃만 재시도합니다.
- 중복 로그아웃 요청은 안전하게 처리합니다.
- 요청 제한 대상이 아닙니다.
- `refresh_token` 쿠키의 Path는 `/api/auth`를 유지하며, `/logout`에서 이 쿠키를 읽지 않습니다 (DEVELOPMENT_RULES 5.7.2).

---

## 3. 카테고리 API (F1-02, F1-08)

### 3.1 카테고리 목록

- 메서드·URL: `GET /api/categories`
- 인증: 불필요
- 권한: 누구나
- 요청: 없음
- 응답 `200`:
```json
{
  "success": true,
  "data": [
    { "id": 1, "name": "한식", "sortOrder": 1 },
    { "id": 2, "name": "중식", "sortOrder": 2 }
  ],
  "timestamp": "..."
}
```
- 주요 오류: 없음

---

## 4. 맛집 API (F1-02, F1-03)

> 구현 상태: 3.1과 4.1~4.5는 구현되었습니다(F1-02는 PR #37 `main` 병합, merge commit `1f885dd`). F1-03(PR #39, `main` 병합 완료, merge commit `123db18`)으로 4.1 `thumbnailUrl`(대표 이미지 URL)과 4.2 `images`(이미지 목록)가 실제 값을 돌려주며, S3 설정이 없으면 URL은 `null`입니다. 아래는 명세와 구현이 아직 다른 부분입니다. 명세 본문은 설계 기준으로 두고, 구현에 맞춰 바꾸지 않았습니다.
> - 4.2 상세의 `favoriteCount`와 `isFavorited`는 실제 찜 데이터입니다 (F1-06). 비회원은 `isFavorited`가 `false`입니다.
> - 4.5 삭제 응답은 `deletedImageCount`, `storageDeleteFailedCount` 두 필드만 있습니다. 본문 설명의 `storageDeleted` 필드는 없습니다. `storageDeleteFailedCount`는 S3 삭제 실패로 `storage_delete_task`에 남은 객체 수입니다. 리뷰 행 삭제는 F1-04에서 구현했습니다. 맛집 삭제 트랜잭션은 찜(F1-06), 리뷰(F1-04), AI 요약 캐시(F1-05) 행을 함께 지웁니다. 이 세 기능은 모두 구현되었습니다.
> - 1.2 공통 응답 형식의 오류 `details` 배열은 아직 응답에 없습니다.

### 4.1 맛집 목록·검색

- 메서드·URL: `GET /api/restaurants`
- 인증: 불필요
- 권한: 누구나
- 요청 (쿼리 파라미터):

| 이름 | 타입 | 기본값 | 설명 |
|------|------|--------|------|
| category | Long | - | 카테고리 ID |
| keyword | String | - | 이름·주소 검색어 (최대 50자) |
| sort | String | latest | `latest` 또는 `rating` |
| page | Integer | 0 | 0부터 시작 |
| size | Integer | 12 | 최대 50 |

- 응답 `200`: 목록 구조(1.2)의 `content` 항목
```json
{
  "id": 10,
  "name": "해운대 돼지국밥",
  "category": { "id": 1, "name": "한식" },
  "address": "부산 해운대구 ...",
  "averageRating": 4.5,
  "reviewCount": 12,
  "thumbnailUrl": "https://<bucket>.s3.<region>.amazonaws.com/restaurants/10/....webp",
  "createdAt": "2026-11-01T12:00:00"
}
```
- 주요 오류: 400 VALIDATION_FAILED (size 초과 등)

### 4.2 맛집 상세

- 메서드·URL: `GET /api/restaurants/{id}`
- 인증: 불필요
- 권한: 누구나 (`isFavorited`, `isOwner`는 회원일 때만 의미 있음)
- 요청: 경로 변수 `id`
- 응답 `200`:
```json
{
  "id": 10,
  "name": "해운대 돼지국밥",
  "category": { "id": 1, "name": "한식" },
  "address": "부산 해운대구 ...",
  "phone": "051-000-0000",
  "description": "...",
  "latitude": 35.1587,
  "longitude": 129.1604,
  "averageRating": 4.5,
  "reviewCount": 12,
  "owner": { "memberId": 1, "nickname": "부산먹보" },
  "images": [
    { "id": 100, "url": "https://...", "sortOrder": 0 }
  ],
  "favoriteCount": 3,
  "isFavorited": false,
  "isOwner": false
}
```
- `isFavorited`, `isOwner`는 비회원이면 `false`입니다.
- 주요 오류: 404 RESTAURANT_NOT_FOUND

### 4.3 맛집 등록

- 메서드·URL: `POST /api/restaurants`
- 인증: 필요
- 권한: 회원 (`USER` 또는 `ADMIN`)
- 요청:
```json
{
  "name": "해운대 돼지국밥",
  "categoryId": 1,
  "address": "부산 해운대구 ...",
  "phone": "051-000-0000",
  "description": "...",
  "latitude": 35.1587,
  "longitude": 129.1604
}
```
- `phone`, `latitude`, `longitude`는 선택 항목입니다. 위도와 경도는 둘 다 입력하거나 둘 다 비워야 합니다. 한쪽만 있으면 400 VALIDATION_FAILED입니다 (구현 규칙, PR #37).
- 응답 `201`: 상세 DTO (4.2 구조). 등록한 회원이 `owner`가 됩니다.
- 주요 오류: 400 VALIDATION_FAILED, 400 CATEGORY_NOT_FOUND, 401 TOKEN_INVALID

### 4.4 맛집 수정 (작성자)

- 메서드·URL: `PUT /api/restaurants/{id}`
- 인증: 필요
- 권한: 작성자 본인 (FR-02-03). 관리자는 이 API로 다른 회원의 맛집을 수정할 수 없고, 11.3을 사용합니다.
- 요청: 4.3과 동일
- 응답 `200`: 상세 DTO (4.2 구조)
- 주요 오류: 400 VALIDATION_FAILED, 400 CATEGORY_NOT_FOUND, 401 TOKEN_INVALID, 403 FORBIDDEN, 404 RESTAURANT_NOT_FOUND

### 4.5 맛집 삭제 (작성자)

- 메서드·URL: `DELETE /api/restaurants/{id}`
- 인증: 필요
- 권한: 작성자 본인 (FR-02-03). 관리자는 11.4를 사용합니다.
- 요청: 경로 변수 `id`
- 처리 (FR-02-09, Q2, FUNCTION_SPEC F1-02): 리뷰, 찜, 이미지 메타데이터, AI 요약을 DB 트랜잭션에서 삭제합니다. S3 이미지 삭제는 커밋 후 수행하며, 실패한 키는 `storage_delete_task`에 기록합니다.
- 응답 `200`:
```json
{
  "success": true,
  "data": { "restaurantId": 10, "deletedImageCount": 3, "storageDeleteFailedCount": 0 },
  "timestamp": "..."
}
```
- `storageDeleteFailedCount`가 0보다 크면 일부 S3 객체가 재시도 대기 중입니다. DB 삭제는 완료된 상태이며, 이 응답은 실패하지 않습니다.
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN, 404 RESTAURANT_NOT_FOUND

---

## 5. 맛집 이미지 API (F1-03)

> 구현 상태 (F1-03, PR #39 `main` 병합 완료, merge commit `123db18`): 5.1과 5.2를 구현했습니다. 형식은 MIME 헤더, 확장자, 파일 앞부분 시그니처(JPEG, PNG, WEBP)를 모두 확인합니다. 한 장 5MB 이하, 맛집당 5장 이하이며 개수는 맛집 행을 잠근 뒤 다시 셉니다. 객체 키는 `restaurants/{restaurantId}/{uuid}.{ext}`이고 원본 파일명은 DB에만 저장합니다. 요청 본문이 6MB를 넘으면 API는 400 `IMAGE_TOO_LARGE`, 화면은 수정 화면 안내로 응답합니다. 객체 URL은 `https://{버킷}.s3.{리전}.amazonaws.com/{키}` 형식입니다. 버킷의 공개 읽기 정책과 CDN은 배포 단계에서 확정합니다(미확정). 리전과 버킷은 환경 변수 `AWS_REGION`, `AWS_S3_BUCKET`입니다. 설정이 없으면 업로드와 삭제는 502 `STORAGE_ERROR`로 실패합니다. 삭제 실패 객체의 자동 재시도는 없습니다. 실패 객체는 `storage_delete_task`에만 남으며, 관리자 수동 재시도는 F1-09에서 구현 완료되었고 PR #48 병합 대기 상태입니다(11.12). 자동 재시도는 여전히 제공하지 않습니다.
> 미검증: 실제 AWS 버킷에 업로드하거나 삭제한 적이 없습니다. S3 연동은 목(mock)으로만 확인했습니다.

### 5.1 이미지 업로드 (작성자)

- 메서드·URL: `POST /api/restaurants/{id}/images`
- 인증: 필요
- 권한: 작성자 본인. 관리자는 11.5를 사용합니다.
- 요청: `Content-Type: multipart/form-data`, 필드 `file` (파일 1개, JPEG·PNG·WEBP, 5MB 이하)
- 처리: S3에 업로드한 뒤 DB에 메타데이터를 저장합니다. DB 저장이 실패하면 업로드한 객체를 삭제하고, 그 삭제도 실패하면 `storage_delete_task`에 기록합니다 (FUNCTION_SPEC F1-03).
- 응답 `201`:
```json
{
  "success": true,
  "data": { "id": 100, "url": "https://...", "sortOrder": 0 },
  "timestamp": "..."
}
```
- 주요 오류: 400 IMAGE_TYPE_NOT_ALLOWED, 400 IMAGE_TOO_LARGE, 400 IMAGE_LIMIT_EXCEEDED, 401 TOKEN_INVALID, 403 FORBIDDEN, 404 RESTAURANT_NOT_FOUND, 502 STORAGE_ERROR

### 5.2 이미지 삭제 (작성자)

- 메서드·URL: `DELETE /api/restaurants/{id}/images/{imageId}`
- 인증: 필요
- 권한: 작성자 본인. 관리자는 11.6을 사용합니다.
- 처리 (FUNCTION_SPEC F1-03): 이미지 메타데이터를 삭제하고, 같은 트랜잭션에서 `storage_delete_task`를 기록한 뒤 커밋합니다. 그 후 S3 객체를 삭제합니다.
- 응답 `200`:
```json
{
  "success": true,
  "data": { "imageId": 100, "storageDeleted": true },
  "timestamp": "..."
}
```
- `storageDeleted`가 `false`이면 DB 삭제는 완료되었고 S3 객체는 재시도 대기 중입니다.
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN, 404 RESTAURANT_NOT_FOUND (맛집 또는 이미지 없음)

---

## 6. 리뷰 API (F1-04)

> 구현 상태 (PR #41, `main` 병합 완료, merge commit `0f8b1f8`): 6.1~6.3을 구현했습니다. 리뷰가 남아 있는 회원은 DB의 FK RESTRICT로 삭제가 차단됩니다. 회원 탈퇴 API는 아직 없습니다(T1: 이번 F1-09 범위에서 제외). 평점은 정수 1~5만 받습니다(소수는 거부). 내용은 공백을 뺀 뒤 1~500자입니다. 목록은 최신순이며 기본 10개, 최대 50개입니다. 작성과 삭제는 맛집 행을 잠근 뒤 리뷰 행에서 평균과 리뷰 수를 다시 계산합니다. `isMine`은 조회한 회원이 작성자일 때만 `true`입니다. AI 요약 캐시(F1-05) 무효화는 아직 없습니다. 명세의 오류 `details` 배열은 아직 없습니다.

### 6.1 리뷰 목록

- 메서드·URL: `GET /api/restaurants/{id}/reviews`
- 인증: 불필요
- 권한: 누구나 (`isMine`은 회원일 때만 의미 있음)
- 요청 (쿼리): `page` (기본 0), `size` (기본 10, 최대 50). 정렬은 최신순 고정.
- 응답 `200`: 목록 구조(1.2)의 `content` 항목
```json
{
  "id": 200,
  "rating": 5,
  "content": "국물이 진하고 좋아요.",
  "author": { "memberId": 2, "nickname": "맛객" },
  "isMine": false,
  "createdAt": "2026-11-02T18:30:00",
  "updatedAt": "2026-11-02T18:30:00"
}
```
- 주요 오류: 404 RESTAURANT_NOT_FOUND

### 6.2 리뷰 작성

- 메서드·URL: `POST /api/restaurants/{id}/reviews`
- 인증: 필요
- 권한: 회원 (`USER` 또는 `ADMIN`)
- 요청:
```json
{ "rating": 5, "content": "국물이 진하고 좋아요." }
```
- 응답 `201`:
```json
{
  "success": true,
  "data": { "id": 200, "rating": 5, "content": "국물이 진하고 좋아요.", "restaurantAverageRating": 4.7, "restaurantReviewCount": 13 },
  "timestamp": "..."
}
```
- 부작용: 맛집 평균 평점·리뷰 수 갱신, AI 요약 캐시 삭제 (F1-05).
- 주요 오류: 400 VALIDATION_FAILED, 401 TOKEN_INVALID, 404 RESTAURANT_NOT_FOUND, 409 REVIEW_ALREADY_EXISTS

### 6.3 리뷰 삭제 (작성자)

- 메서드·URL: `DELETE /api/reviews/{reviewId}`
- 인증: 필요
- 권한: 리뷰 작성자 본인 (FR-04-03). 관리자는 11.8을 사용합니다.
- 응답 `200`:
```json
{
  "success": true,
  "data": { "restaurantAverageRating": 4.5, "restaurantReviewCount": 12 },
  "timestamp": "..."
}
```
- 부작용: 평균 평점·리뷰 수 갱신, AI 요약 캐시 삭제.
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN, 404 REVIEW_NOT_FOUND

---

## 7. AI 리뷰 요약 API (F1-05)

> 구현 상태 (PR #43, `main` 병합 완료, merge commit `39532fa`): 7.1을 구현했습니다. 응답 필드는 명세 예시와 같습니다. `cached`와 `createdAt`은 READY일 때만, `message`는 NOT_ENOUGH_REVIEWS와 UNAVAILABLE일 때만 나옵니다. AI 호출은 Spring AI OpenAI 스타터로 OpenRouter의 OpenAI 호환 엔드포인트를 부르며 키와 모델 ID는 환경 변수 `OPENROUTER_API_KEY`, `OPENROUTER_MODEL`에서만 읽습니다. 키나 모델 ID가 없으면 외부 호출 없이 UNAVAILABLE을 돌려줍니다. 요약은 최신 리뷰 30개와 본문 6000자 이내만 쓰고, 작성자 이름과 ID는 보내지 않습니다. 실제 OpenRouter 호출은 아직 검증하지 않았습니다.

### 7.1 맛집 AI 요약 조회

- 메서드·URL: `GET /api/restaurants/{id}/summary`
- 인증: 불필요
- 권한: 누구나
- 요청: 경로 변수 `id`
- 처리: 리뷰 3개 미만이면 AI를 호출하지 않습니다. 캐시가 있으면 캐시를 반환하고, 없으면 OpenRouter를 호출해 저장한 뒤 반환합니다. 모델은 `OPENROUTER_MODEL`을 사용합니다 (FR-05-02).

응답 `200` — 리뷰 3개 미만:
```json
{
  "success": true,
  "data": { "status": "NOT_ENOUGH_REVIEWS", "summary": null, "reviewCount": 2, "message": "리뷰 3개 이상이 되면 AI 요약을 볼 수 있습니다." },
  "timestamp": "..."
}
```

응답 `200` — 요약 제공 (캐시 또는 신규 생성):
```json
{
  "success": true,
  "data": { "status": "READY", "summary": "진한 국물과 넉넉한 고기 양이 특징입니다. ...", "reviewCount": 12, "cached": true, "createdAt": "2026-11-03T09:00:00" },
  "timestamp": "..."
}
```

응답 `200` — AI 실패 (상세 화면은 정상 표시):
```json
{
  "success": true,
  "data": { "status": "UNAVAILABLE", "summary": null, "reviewCount": 12, "message": "요약을 불러올 수 없습니다. 잠시 후 다시 시도해 주세요." },
  "timestamp": "..."
}
```

- `status` 값: `NOT_ENOUGH_REVIEWS`, `READY`, `UNAVAILABLE`
- `UNAVAILABLE`의 `message`는 두 가지다. AI 호출 실패는 "요약을 불러올 수 없습니다. 잠시 후 다시 시도해 주세요.", AI 키·모델이 설정되지 않은 경우는 "지금은 AI 리뷰 요약을 제공하지 않습니다. 아래 리뷰를 직접 확인해 주세요."다. 캐시된 요약이 있으면 설정과 무관하게 `READY`다.
- 주요 오류: 404 RESTAURANT_NOT_FOUND. AI 실패는 오류가 아니라 `status: UNAVAILABLE`로 응답합니다.

---

## 8. 찜 API (F1-06)

> 구현 상태 (F1-06, PR #45, `main` 병합 완료, merge commit `c9cb668`): 8.1~8.3을 구현했습니다. 응답 형식과 오류 코드는 명세와 같습니다. 경로는 명세대로 `/api/me/favorites`를 유지했습니다. 찜 목록 화면 경로는 명세대로 `/favorites`입니다. 찜 행 삭제는 맛집 삭제 트랜잭션에 있고, 회원 삭제는 DB CASCADE입니다(회원 탈퇴 API는 아직 없습니다). 맛집 목록 카드에도 찜 버튼이 있습니다(F1-06 보완). 목록 API(4.1)는 찜 정보를 주지 않으며, 카드의 찜 상태는 화면에서만 표시합니다. 브라우저 화면 검증은 하지 않았습니다.

### 8.1 찜하기

- 메서드·URL: `POST /api/restaurants/{id}/favorite`
- 인증: 필요
- 권한: 회원 (`USER` 또는 `ADMIN`)
- 요청: 경로 변수 `id`
- 응답 `201`: `{ "success": true, "data": { "restaurantId": 10, "favorited": true, "favoriteCount": 4 }, "timestamp": "..." }`
- 주요 오류: 401 TOKEN_INVALID, 404 RESTAURANT_NOT_FOUND, 409 FAVORITE_ALREADY_EXISTS

### 8.2 찜 취소

- 메서드·URL: `DELETE /api/restaurants/{id}/favorite`
- 인증: 필요
- 권한: 회원 (본인 찜만 취소)
- 요청: 경로 변수 `id`
- 응답 `200`: `{ "success": true, "data": { "restaurantId": 10, "favorited": false, "favoriteCount": 3 }, "timestamp": "..." }`
- 주요 오류: 401 TOKEN_INVALID, 404 FAVORITE_NOT_FOUND

### 8.3 내 찜 목록

- 메서드·URL: `GET /api/me/favorites`
- 인증: 필요
- 권한: 회원 본인
- 요청 (쿼리): `page` (기본 0), `size` (기본 12, 최대 50). 정렬: 찜한 시각 내림차순.
- 응답 `200`: 목록 구조(1.2), `content` 항목은 맛집 목록 항목(4.1)과 같음
- 주요 오류: 401 TOKEN_INVALID

---

## 9. AI 맛집 추천 API (F1-07)

> 구현 상태 (F1-07, PR #46, `main` 병합 완료, merge commit `9206026`): 9.1을 구현했습니다. 응답 필드는 명세 예시와 같습니다. 후보는 최근 등록 순 최대 100곳입니다. 응답의 `candidateCount`는 AI에 보낸 후보 수입니다. 카드의 이름, 카테고리, 평점은 DB 후보 값입니다. AI가 준 ID 중 후보에 없는 것은 버리고, 같은 ID는 한 번만 쓰며, 최대 5개만 돌려줍니다. 추천 이유는 300자까지 남깁니다. AI 응답은 순수 JSON 배열이어야 하며 마크다운 코드 블록으로 감싼 응답은 `AI_RESPONSE_INVALID`입니다. 결과가 없으면 `recommendations`는 빈 배열이고 `message`가 있습니다. 추천 결과는 저장하지 않습니다. 실제 OpenRouter 호출은 아직 검증하지 않았습니다. 화면 `/recommend`는 10절을 봅니다.

### 9.1 추천 요청

- 메서드·URL: `POST /api/recommendations`
- 인증: 필요
- 권한: 회원 (`USER` 또는 `ADMIN`)
- 요청:
```json
{ "preference": "2명이서 조용히 먹을 매운 국물 요리" }
```
- 처리: 후보는 DB에 등록된 맛집만 사용합니다 (FR-07-02). 모델은 `OPENROUTER_MODEL`을 사용합니다. AI가 반환한 `restaurantId`가 후보에 없으면 제외합니다 (FR-07-03).
- 응답 `200`:
```json
{
  "success": true,
  "data": {
    "recommendations": [
      { "restaurantId": 10, "name": "해운대 돼지국밥", "category": "한식", "averageRating": 4.5, "reason": "진한 국물과 조용한 분위기가 취향에 맞습니다." }
    ],
    "candidateCount": 42,
    "message": null
  },
  "timestamp": "..."
}
```
- 최대 5개까지 반환합니다.
- 후보가 없으면 `recommendations: []`, `message: "등록된 맛집이 없어 추천할 수 없습니다."`. AI는 호출하지 않습니다 (FR-07-05).
- 주요 오류: 400 VALIDATION_FAILED (1~200자), 401 TOKEN_INVALID, 502 AI_UNAVAILABLE, 502 AI_RESPONSE_INVALID

---

## 10. 화면 URL (Thymeleaf)

| 경로 | 메서드 | 인증 | 권한 | 설명 | 관련 기능 |
|------|--------|------|------|------|-----------|
| `/` | GET | 불필요 | 누구나 | 메인 페이지 (검색, 지역·음식 종류 탐색, 안내 배너, 오늘의 추천, 리뷰가 많은 맛집, 지역별·음식 종류별 맛집, 사진, 최근 등록 맛집, 맛집 이야기, 공지사항) | F1-08 |
| `/notices`, `/notices/{id}` | GET | 불필요 | 누구나 | 공지사항 목록(고정 공지 먼저)·상세. 없는 번호는 목록으로 이동 | F1-08 |
| `/stories`, `/stories/{slug}` | GET | 불필요 | 누구나 | 맛집 이야기 목록(`theme`로 주제 필터)·상세(관련 맛집 최대 8곳). 없는 글은 목록으로 이동 | F1-08 |
| `/about`, `/guide`, `/support`, `/policy` | GET | 불필요 | 누구나 | 서비스 소개, 이용 안내, 고객센터(자주 묻는 질문, `SITE_CONTACT_EMAIL`이 있으면 문의 메일), 운영 정책·사진 출처 | F1-08 |
| `/login` | GET | 불필요 | 누구나 | 로그인 폼, Google 로그인 버튼, 오류 메시지(`error` 쿼리) | F1-01 |
| `/signup` | GET | 불필요 | 누구나 | 회원가입 폼 | F1-01 |
| `/signup` | POST | 불필요 | 누구나 | 회원가입 제출 (2.9) | F1-01 |
| `/login` | POST | 불필요 | 누구나 | 로그인 제출 (2.10) | F1-01 |
| `/logout` | POST | 세션 | 누구나 | 화면 로그아웃 (2.11) | F1-01 |
| `/mypage` | GET | 세션 필요 | 회원 본인 | 계정 설정: Google 계정 연동·해제, 로컬 비밀번호 설정(Google 전용 회원), 내 정보 | F1-01 |
| `/restaurants` | GET | 불필요 | 누구나 | 맛집 목록·검색 (`category`, `keyword`, `sort`, `page`) | F1-02 |
| `/restaurants/{id}` | GET | 불필요 | 누구나 | 맛집 상세 (이미지, 리뷰, AI 요약, 찜 버튼). 작성자에게는 수정·삭제 버튼 표시 | F1-02, F1-04, F1-05, F1-06 |
| `/restaurants/new` | GET | 세션 필요 | 회원 | 맛집 등록 폼 | F1-02 |
| `/restaurants/{id}/edit` | GET | 세션 필요 | 작성자 | 맛집 수정 폼 및 이미지 관리 | F1-02, F1-03 |
| `/restaurants/{id}/images` | POST | 세션 필요 (CSRF) | 작성자 | 수정 화면에서 사진 업로드 (multipart `file`) | F1-03 |
| `/restaurants/{id}/images/{imageId}/delete` | POST | 세션 필요 (CSRF) | 작성자 | 수정 화면에서 사진 삭제 | F1-03 |
| `/restaurants/{id}/reviews` | POST | 세션 필요 (CSRF) | 회원 | 맛집 상세 화면의 리뷰 작성 폼 제출 | F1-04 |
| `/reviews/{reviewId}/delete` | POST | 세션 필요 (CSRF) | 작성자 | 맛집 상세 화면의 본인 리뷰 삭제 | F1-04 |
| `/favorites` | GET | 세션 필요 | 회원 본인 | 내 찜 목록 (페이지, 최신 찜 순) | F1-06 |
| `/restaurants/{id}/favorite` | POST | 세션 필요 (CSRF) | 회원 | 맛집 상세의 찜하기 제출 | F1-06 |
| `/restaurants/{id}/favorite/delete` | POST | 세션 필요 (CSRF) | 회원 본인 | 맛집 상세 또는 찜 목록의 찜 취소 제출 (`from=favorites`면 찜 목록으로 돌아감) | F1-06 |
| `/recommend` | GET | 세션 필요 | 회원 | AI 추천 입력 화면 | F1-07 |
| `/recommend` | POST | 세션 필요 (CSRF) | 회원 | 추천 받기 제출. 같은 화면에 결과 또는 오류 안내를 표시 | F1-07 |
| `/admin` | GET | 세션 필요 | ADMIN | 관리자 대시보드 | F1-09 |
| `/admin/restaurants` | GET | 세션 필요 | ADMIN | 전체 맛집 목록, 수정·삭제 | F1-09 |
| `/admin/reviews` | GET | 세션 필요 | ADMIN | 전체 리뷰 목록, 삭제 | F1-09 |
| `/admin/members` | GET | 세션 필요 | ADMIN | 회원 목록·상세 | F1-09 |
| `/admin/storage-deletions` | GET | 세션 필요 | ADMIN | S3 삭제 재시도 대기 목록, 재시도 | F1-09 |

- 권한 없는 `/admin/**` 화면 요청은 403 화면을 보여 줍니다. 로그인하지 않았다면 `/login`으로 이동합니다.
- 구현 상태: `/`(메인 홈)는 F1-08에서 구현되어 PR #47(merge commit `7b20233`)로 `main` 병합 완료되었다. 최신 맛집 8곳, 카테고리 탐색, 검색 진입을 보여 주고 PR #25의 임시 홈 화면을 대체한다. `/login`, `/signup`, `/logout`(POST)은 `main` 병합 완료(PR #25, `d1b9e1d`, 6.19; 보완 PR #26, 6.20). `/signup/google/nickname`(GET·POST)은 `main` 병합 완료(PR #28, 6.21). Google 로그인 시작과 콜백은 화면 URL 표 밖의 OAuth2 경로로 2.5에 명시되어 있다. `/mypage`(마이페이지, 연결·해제·비밀번호 설정 포함)와 `/mypage/password`는 PR #30(`feat/stage2-4-google-account-linking`, merge commit `05778895c03da90ad56570e5ddae3485acc97ba9`, 6.22)에서 구현했으며 `main` 병합 완료입니다. `/restaurants`(목록), `/restaurants/{id}`(상세), `/restaurants/new`, `/restaurants/{id}/edit`(사진 관리 포함)는 F1-02(PR #37, merge commit `1f885dd`, `main` 병합 완료)와 F1-03(PR #39, `main` 병합 완료)으로 구현되어 있다. 작성자 본인 확인은 서비스 계층에서 한다. `/restaurants/new`, `/restaurants/{id}/edit`, `/restaurants/*/delete`, `/restaurants/*/images/**`는 화면 세션 인증 필수다. `/favorites`(찜 목록)와 `/restaurants/{id}/favorite`, `/restaurants/{id}/favorite/delete`(찜 제출)는 F1-06으로 구현되어 PR #45(merge commit `c9cb668`)로 `main` 병합 완료되었다. 찜 목록과 찜 제출은 화면 세션 인증이 필요하다. `/recommend`(GET 입력, POST 추천)는 F1-07 PR #46(merge commit `9206026`)으로 `main` 병합 완료되었다. 화면 세션 인증이 필요하다. `/admin/**`(관리자 대시보드, 맛집·리뷰 관리, 회원 조회, S3 삭제 재시도 화면)는 F1-09에서 구현되어 ADMIN 권한으로 보호된다(PR 병합 전). 화면 URL 표의 모든 경로는 구현되어 있다. 현재 미구현 화면 URL은 없다.
- 화면 폼 제출(등록, 수정, 리뷰, 찜)은 위 REST API를 `fetch`로 호출하거나 일반 폼 POST(Spring MVC 컨트롤러)로 처리합니다. 구현 방식은 `DEVELOPMENT_RULES.md`의 6.3절을 따릅니다.

---

## 11. 관리자 API (F1-09)

> 구현 상태 (F1-09, PR #48 `main` 병합 완료, merge commit `4a2a11c`): 11.1~11.12를 구현했습니다. 경로, 요청 쿼리, 응답 필드는 명세와 같습니다. 회원 정지, 탈퇴, 권한 변경 API는 없습니다(T1, T2). 최근 7일은 서비스 시간대 `Asia/Seoul` 기준으로 오늘을 포함한 7일입니다. S3 재시도는 자동 스케줄러가 없고, 한 프로세스에서 동시에 한 번만 돕니다. 동시 요청은 409 `STORAGE_RETRY_RUNNING`입니다. S3 DeleteObject는 없는 객체에도 성공을 돌려주므로 이미 지워진 객체는 성공으로 처리됩니다. 관리자 맛집·이미지·리뷰 작업은 작성자 확인만 생략하고, 나머지 흐름은 일반 API와 같습니다. 실제 AWS S3 검증은 하지 않았습니다.

모든 관리자 API는 `ADMIN` 권한이 필요합니다 (FR-09-07, FR-09-08). 권한 없는 요청은 403 `FORBIDDEN`, 로그인하지 않은 요청은 401 `TOKEN_INVALID`를 반환합니다.

관리자는 자신이 작성한 맛집과 리뷰에 대해서는 일반 회원과 같은 API(4.x, 5.x, 6.x)를 사용합니다. 다른 회원의 콘텐츠는 이 절의 API로만 관리합니다.

### 11.1 관리자 대시보드

- 메서드·URL: `GET /api/admin/dashboard`
- 인증: 필요
- 권한: ADMIN
- 요청: 없음
- 응답 `200`:
```json
{
  "success": true,
  "data": {
    "memberCount": 120,
    "restaurantCount": 45,
    "reviewCount": 310,
    "newRestaurantsLast7Days": 6,
    "newReviewsLast7Days": 21,
    "pendingStorageDeletionCount": 2
  },
  "timestamp": "..."
}
```
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN

### 11.2 전체 맛집 목록

- 메서드·URL: `GET /api/admin/restaurants`
- 인증: 필요
- 권한: ADMIN
- 요청 (쿼리): `keyword` (이름·주소, 선택), `categoryId` (선택), `sort` (`latest` 기본, `rating`), `page` (기본 0), `size` (기본 20, 최대 50)
- 응답 `200`: 목록 구조(1.2)의 `content` 항목
```json
{
  "id": 10,
  "name": "해운대 돼지국밥",
  "category": { "id": 1, "name": "한식" },
  "address": "부산 해운대구 ...",
  "averageRating": 4.5,
  "reviewCount": 12,
  "imageCount": 3,
  "owner": { "memberId": 1, "nickname": "부산먹보", "email": "user@example.com" },
  "createdAt": "2026-11-01T12:00:00"
}
```
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN

### 11.3 맛집 수정 (관리자)

- 메서드·URL: `PUT /api/admin/restaurants/{id}`
- 인증: 필요
- 권한: ADMIN
- 요청: 4.3과 같은 필드. 작성자(`owner`)는 바꾸지 않습니다.
- 응답 `200`: 상세 DTO (4.2 구조)
- 주요 오류: 400 VALIDATION_FAILED, 400 CATEGORY_NOT_FOUND, 401 TOKEN_INVALID, 403 FORBIDDEN, 404 RESTAURANT_NOT_FOUND

### 11.4 맛집 삭제 (관리자)

- 메서드·URL: `DELETE /api/admin/restaurants/{id}`
- 인증: 필요
- 권한: ADMIN
- 처리: 4.5와 같은 삭제 정책을 따릅니다 (FR-09-02, FR-02-09).
- 응답 `200`: 4.5와 같은 구조 (`restaurantId`, `deletedImageCount`, `storageDeleteFailedCount`)
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN, 404 RESTAURANT_NOT_FOUND

### 11.5 이미지 업로드 (관리자)

- 메서드·URL: `POST /api/admin/restaurants/{id}/images`
- 인증: 필요
- 권한: ADMIN
- 요청·응답·처리: 5.1과 같습니다.
- 주요 오류: 400 IMAGE_TYPE_NOT_ALLOWED, 400 IMAGE_TOO_LARGE, 400 IMAGE_LIMIT_EXCEEDED, 401 TOKEN_INVALID, 403 FORBIDDEN, 404 RESTAURANT_NOT_FOUND, 502 STORAGE_ERROR

### 11.6 이미지 삭제 (관리자)

- 메서드·URL: `DELETE /api/admin/restaurants/{id}/images/{imageId}`
- 인증: 필요
- 권한: ADMIN
- 요청·응답·처리: 5.2와 같습니다.
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN, 404 RESTAURANT_NOT_FOUND

### 11.7 전체 리뷰 목록

- 메서드·URL: `GET /api/admin/reviews`
- 인증: 필요
- 권한: ADMIN
- 요청 (쿼리): `restaurantId` (선택), `memberId` (선택), `page` (기본 0), `size` (기본 20, 최대 50). 정렬: 최신순.
- 응답 `200`: 목록 구조(1.2)의 `content` 항목
```json
{
  "id": 200,
  "restaurant": { "id": 10, "name": "해운대 돼지국밥" },
  "author": { "memberId": 2, "nickname": "맛객", "email": "foodie@example.com" },
  "rating": 5,
  "content": "국물이 진하고 좋아요.",
  "createdAt": "2026-11-02T18:30:00"
}
```
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN

### 11.8 리뷰 삭제 (관리자)

- 메서드·URL: `DELETE /api/admin/reviews/{reviewId}`
- 인증: 필요
- 권한: ADMIN
- 처리: 6.3과 같이 맛집 평균·리뷰 수를 갱신하고 AI 요약 캐시를 삭제합니다 (FR-09-03).
- 응답 `200`: 6.3과 같은 구조 (`restaurantAverageRating`, `restaurantReviewCount`)
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN, 404 REVIEW_NOT_FOUND

### 11.9 회원 목록

- 메서드·URL: `GET /api/admin/members`
- 인증: 필요
- 권한: ADMIN
- 요청 (쿼리): `keyword` (이메일·닉네임, 선택), `page` (기본 0), `size` (기본 20, 최대 50)
- 응답 `200`: 목록 구조(1.2)의 `content` 항목
```json
{
  "memberId": 1,
  "email": "user@example.com",
  "nickname": "부산먹보",
  "role": "USER",
  "googleLinked": false,
  "restaurantCount": 3,
  "reviewCount": 7,
  "createdAt": "2026-10-01T09:00:00"
}
```
- 회원 정지, 탈퇴, 권한 변경 기능은 이 명세에 포함하지 않습니다 (T1, T2).
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN

### 11.10 회원 상세

- 메서드·URL: `GET /api/admin/members/{memberId}`
- 인증: 필요
- 권한: ADMIN
- 요청: 경로 변수 `memberId`
- 응답 `200`: 11.9의 항목과 같은 구조
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN, 404 MEMBER_NOT_FOUND

### 11.11 S3 삭제 재시도 대기 목록

- 메서드·URL: `GET /api/admin/storage-deletions`
- 인증: 필요
- 권한: ADMIN
- 요청 (쿼리): `page` (기본 0), `size` (기본 20, 최대 50). 정렬: 생성 시각 오래된 순.
- 응답 `200`: 목록 구조(1.2)의 `content` 항목
```json
{
  "id": 5,
  "s3Key": "restaurants/10/3f2a....webp",
  "retryCount": 2,
  "lastError": "S3 timeout",
  "createdAt": "2026-11-04T10:00:00",
  "updatedAt": "2026-11-05T10:00:00"
}
```
- `lastError`는 비밀 정보를 포함하지 않습니다 (DEVELOPMENT_RULES 5.3).
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN

### 11.12 S3 삭제 재시도

- 메서드·URL: `POST /api/admin/storage-deletions/retry`
- 인증: 필요
- 권한: ADMIN
- 요청: 본문 없음
- 처리: `storage_delete_task`의 행을 하나씩 S3에서 삭제합니다. 성공하면 행을 삭제하고, 실패하면 `retry_count`를 올리고 `last_error`를 기록합니다. S3에 객체가 이미 없으면 성공으로 처리합니다.
- 응답 `200`:
```json
{
  "success": true,
  "data": { "processed": 2, "succeeded": 1, "failed": 1 },
  "timestamp": "..."
}
```
- 개별 객체 실패는 오류가 아니므로 `200`으로 응답합니다.
- 주요 오류: 401 TOKEN_INVALID, 403 FORBIDDEN, 409 STORAGE_RETRY_RUNNING

---

## 12. 엔드포인트 요약

| 메서드 | 경로 | 인증 | 권한 | 기능 |
|--------|------|------|------|------|
| POST | /api/auth/signup | 불필요 | 누구나 | F1-01 |
| POST | /api/auth/login | 불필요 | 누구나 | F1-01 |
| POST | /api/auth/refresh | Refresh 쿠키 | 유효한 Refresh Token | F1-01 |
| POST | /api/auth/logout | 불필요 | 누구나 | F1-01 |
| GET | /oauth2/authorization/google | 불필요 | 누구나 | F1-01 |
| GET | /login/oauth2/code/google | 불필요 (OAuth 콜백) | 누구나 | F1-01 |
| POST | /signup | 불필요 | 누구나 | F1-01 (화면, 2.9) |
| POST | /login | 불필요 | 누구나 | F1-01 (화면, 2.10) |
| POST | /logout | 세션 | 누구나 | F1-01 (화면, 2.11) |
| GET | /mypage | 세션 | 로그인 회원 본인 | F1-01 (화면, 10) |
| POST | /mypage/google/link | 세션 | 로그인 회원 본인 | F1-01 (화면, 2.6) |
| POST | /mypage/google/unlink | 세션 | 로그인 회원 본인 (비밀번호 재확인) | F1-01 (화면, 2.7) |
| GET, POST | /mypage/password | 세션 | Google 전용 회원 본인 (비밀번호 없는 회원) | F1-01 (화면, 2.7.1) |
| GET, POST | /signup/google/nickname | 가입 진행 상태 | Google 신규 가입 진행자 | F1-01 (화면, 2.5.1) |
| GET | /api/auth/me | 필요 | 회원 본인 | F1-01 |
| GET | /api/categories | 불필요 | 누구나 | F1-02, F1-08 |
| GET | /api/restaurants | 불필요 | 누구나 | F1-02 |
| GET | /api/restaurants/{id} | 불필요 | 누구나 | F1-02 |
| POST | /api/restaurants | 필요 | 회원 | F1-02 |
| PUT | /api/restaurants/{id} | 필요 | 작성자 | F1-02 |
| DELETE | /api/restaurants/{id} | 필요 | 작성자 | F1-02 |
| POST | /api/restaurants/{id}/images | 필요 | 작성자 | F1-03 |
| DELETE | /api/restaurants/{id}/images/{imageId} | 필요 | 작성자 | F1-03 |
| GET | /api/restaurants/{id}/reviews | 불필요 | 누구나 | F1-04 |
| POST | /api/restaurants/{id}/reviews | 필요 | 회원 | F1-04 |
| DELETE | /api/reviews/{reviewId} | 필요 | 작성자 | F1-04 |
| GET | /api/restaurants/{id}/summary | 불필요 | 누구나 | F1-05 |
| POST | /api/restaurants/{id}/favorite | 필요 | 회원 | F1-06 |
| DELETE | /api/restaurants/{id}/favorite | 필요 | 회원 | F1-06 |
| GET | /api/me/favorites | 필요 | 회원 본인 | F1-06 |
| POST | /api/recommendations | 필요 | 회원 | F1-07 |
| GET | /api/admin/dashboard | 필요 | ADMIN | F1-09 |
| GET | /api/admin/restaurants | 필요 | ADMIN | F1-09 |
| PUT | /api/admin/restaurants/{id} | 필요 | ADMIN | F1-09 |
| DELETE | /api/admin/restaurants/{id} | 필요 | ADMIN | F1-09 |
| POST | /api/admin/restaurants/{id}/images | 필요 | ADMIN | F1-09 |
| DELETE | /api/admin/restaurants/{id}/images/{imageId} | 필요 | ADMIN | F1-09 |
| GET | /api/admin/reviews | 필요 | ADMIN | F1-09 |
| DELETE | /api/admin/reviews/{reviewId} | 필요 | ADMIN | F1-09 |
| GET | /api/admin/members | 필요 | ADMIN | F1-09 |
| GET | /api/admin/members/{memberId} | 필요 | ADMIN | F1-09 |
| GET | /api/admin/storage-deletions | 필요 | ADMIN | F1-09 |
| POST | /api/admin/storage-deletions/retry | 필요 | ADMIN | F1-09 |
