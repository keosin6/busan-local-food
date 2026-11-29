# AWS 인수인계 감사와 미병합 브랜치 조사 (Stage 11)

> 상태: 감사 문서. 이 문서 작성 중 AWS 자원, IAM, 서버에는 접근하지 않았다. 모든 AWS 항목은 사용자가 전달한 인수인계 내용이거나, 저장소 코드에서 확인한 내용이다. 실제 서버 상태는 운영자가 읽기 전용 명령으로 확인해야 한다.
> 계정 ID, 역할 ARN, 버킷 이름, 인스턴스 ID는 저장소에 넣지 않고 자리표시자(`<...>`)로 적는다.

## 0. 조사 범위와 기준

| 항목 | 값 |
|---|---|
| 기준 `main` | `ab39f1d` (PR #49 squash 병합) |
| 감사 브랜치 | `docs/aws-handover-audit` (`main` 기준) |
| 조사 대상 미병합 브랜치 | `claude/zealous-keller-8tll4p` (`main`보다 4커밋 앞, 뒤처진 커밋 없음, 29개 파일) |
| 조사한 저장소 기준 파일 | `.github/workflows/deploy.yml`, `deploy/scripts/deploy.sh`, `deploy/scripts/setup-ec2.sh`, `deploy/scripts/backup-mysql.sh`, `deploy/systemd/`, `deploy/nginx/`, `deploy/env/app.env.example`, `docs/DEPLOYMENT.md`, `build.gradle` |

**상태 표기**
- 확인 완료: 저장소 코드나 문서를 직접 읽어 확인했다. AWS 자원과는 무관하다.
- 사용자 인수인계 기준: 사용자가 전달한 내용이다. 검증하지 않았다.
- 코드에서 확인: 저장소 코드에서 확인했다.
- 운영자 확인 필요: AWS 콘솔이나 서버에서 읽기 전용으로 확인해야 한다.
- 불일치: 저장소 설계와 인수인계 내용이 다르다.
- 미검증: 실행하거나 측정하지 않았다.
- 결정 필요: 사용자가 정해야 한다.

## 1. 미병합 브랜치 `claude/zealous-keller-8tll4p` 조사

### 1.1 커밋 목록

| 커밋 | 제목 | 목적 | 판정 |
|---|---|---|---|
| `01303b6` | docs: PROGRESS에 PR #49 병합 완료 상태 동기화 | PR #49 병합 후 PROGRESS 상태 정정 | 유효. `main`의 PROGRESS에는 아직 "PR #49 병합 대기", "PR로 올린다"가 남아 있다 (확인 완료) |
| `db8a709` | docs: PR #49 병합 후 PROGRESS 상태 동기화 보완 | 11단계 행, 6.49 포함 항목, 7절 다음 작업 8단계 | 유효 (위와 같은 이유) |
| `647f932` | feat: AI 무료 모델 검사(`:free`)와 하루 5회 호출 한도 | OpenRouter 무료 모델 검사, 호출 한도 | 신규 기능. `main`에 없음 (확인 완료) |
| `9206715` | feat: AI 호출 한도를 회원별 하루 5회로 변경 | 한도를 서비스 전체에서 회원별로 변경, 비회원 요약 생성 제한 | 신규 기능. 아래 1.3, 1.4의 문제를 함께 확인해야 한다 |

### 1.2 변경 파일 분류 (29개)

- 문서 6개: `README.md`, `docs/API_SPEC.md`, `docs/DEPLOYMENT.md`, `docs/DEVELOPMENT_RULES.md`, `docs/PROGRESS.md`
- AI 설정과 호출 (main 코드): `AiConfig`, `OpenRouterProperties`, `OpenRouterChatModelClient`, 신규 `AiDailyCallLimiter`
- 요약과 추천 서비스·컨트롤러: `ReviewSummaryService`, `RestaurantRecommendationService`, `ReviewSummaryApiController`, `RecommendationApiController`, `RecommendationScreenController`, `RestaurantScreenController`
- 공통: `ErrorCode`(`AI_DAILY_LIMIT` 추가), 신규 `MemberPrincipal`
- 테스트 11개: AI 설정·한도·요약·추천·화면·API 테스트

(사용자는 28개라고 했으나 실제 `git diff --stat`은 29개다.)

### 1.3 `main`과의 관계

- `main`에 이미 반영된 내용: 없음. `AiDailyCallLimiter`, `MemberPrincipal`, `freeModel`, `AI_DAILY_LIMIT`는 `main`에 존재하지 않는다 (확인 완료).
- 중복: 없음. 브랜치는 `main` 위에 있고 `main`의 뒤처진 커밋은 없다.
- 충돌: 없음. 단, 이 브랜치는 `ReviewSummaryService.summaryFor`와 `RestaurantRecommendationService.recommend`의 시그니처를 바꾼다. 이 두 메서드를 쓰는 다른 브랜치가 생기면 충돌한다.
- 인증 구조: 변경하지 않는다. `MemberPrincipal`은 기존 `AccessTokenAuthentication`의 principal(회원 ID, `Long`)을 읽는다. `AdminAccess`와 같은 방식이다 (코드에서 확인).

### 1.4 확인한 문제

1. **요약 API 문서의 모순**: `docs/API_SPEC.md` 7.1에 "인증: 불필요"와 "캐시가 없는 맛집의 새 요약 생성은 로그인 회원만 할 수 있습니다"가 같이 있다. 같은 절 안에서 충돌한다. 기능 PR에서 한쪽을 고쳐야 한다.
2. **요약 생성 권한의 변경**: 기존 명세는 "비회원도 조회한다"였다. 이 브랜치는 캐시가 없는 맛집의 새 요약 생성을 회원에게만 허용한다. 이는 명세 변경이며, 승인 대상이다. 상세 화면의 비회원 방문자는 캐시가 없으면 로그인 안내만 본다.
3. **한도 소비 시점**: 한도는 외부 호출 직전에 소비되고, 호출이 실패해도 소비된다. 비용 기준으로는 맞다. 실패가 반복되면 회원이 한도를 빨리 소진할 수 있다.
4. **메모리 한도**: 한도는 프로세스 메모리에 있다. 재시작하면 0부터 다시 센다. EC2가 한 대라면 허용 가능하지만, 여러 대로 늘리면 한도가 대수만큼 늘어난다.
5. **테스트 격리**: DB 테스트는 Spring 컨텍스트에서 한도 빈을 공유한다. 테스트마다 저장된 회원 ID를 쓰도록 고쳐서 해결했다 (로컬 격리 MySQL로 확인).
6. **무료 모델 검사**: 운영 기동 때 `:free`가 아니면 기동을 막는다. 호출 직전에도 막는다. 설정이 비어 있으면 기동은 되고 호출은 UNAVAILABLE이다. 이 동작은 `AiConfigWiringTest`로 확인했다.
7. **요약 흐름의 순서**: 캐시 조회, 설정 확인, 회원 확인, 단일 비행(single-flight), 한도 소비 순서다. 한도 확인은 리뷰 수 확인 뒤, 외부 호출 전에 있다. 순서상 문제는 찾지 못했다.

### 1.5 권고

- **통째로 병합하지 않는다.** 문서 모순(1.4의 1번)과 명세 변경(2번)을 먼저 결정한다.
- **문서 커밋 `01303b6`, `db8a709`**: PR #49 병합 뒤 상태를 정정하는 문서 변경이다. 유효하므로 별도 문서 PR로 `main`에 반영할 수 있다. 이 감사 브랜치에는 가져오지 않는다 (cherry-pick 금지). 충돌을 피하기 위해서다.
- **AI 기능 커밋 `647f932`, `9206715`**: 별도 기능 PR로 올린다. 올리기 전에 1.4의 1·2번을 해결하고, 요약 명세 변경을 사용자가 승인해야 한다.
- 사용자가 결정할 항목: 비회원 요약 생성 허용 여부, 한도 정책(회원별 5회 유지, 요약과 추천의 합계), 한도 소비 기준(실패도 셀지).

## 2. 저장소 배포 설계 (기준)

| 항목 | 저장소 기준 | 출처 |
|---|---|---|
| 워크플로 | `.github/workflows/deploy.yml`, 동시성 그룹 `production-deploy` | 확인 완료 |
| 아티팩트 경로 | `s3://${DEPLOY_ARTIFACT_BUCKET}/releases/${GITHUB_SHA}.jar` | 확인 완료 |
| 배포 스크립트 | `/opt/busan-local-food/bin/deploy.sh <git-sha> <expected-sha256>` | 확인 완료 |
| SHA-256 검증 | CI가 계산해 전달, 서버 `deploy.sh`가 내려받은 파일을 다시 검사 | 확인 완료 |
| 호출 수단 | SSM Run Command (`AWS-RunShellScript`) | 확인 완료 |
| 서비스명 | `busan-local-food` (`/etc/systemd/system/busan-local-food.service`) | 확인 완료 |
| 환경 파일 | `/etc/busan-local-food/app.env` (유닛), `/etc/busan-local-food/deploy.env` (`DEPLOY_ARTIFACT_BUCKET`) | 확인 완료 |
| 헬스 체크 | `GET http://127.0.0.1:8080/`가 200 | 확인 완료 |
| 자동 롤백 | 실패 시 직전 JAR로 복구, 종료 코드 2·3·4 | 확인 완료 |
| 백업 | `/opt/busan-local-food/bin/backup-mysql.sh`, `BACKUP_S3_BUCKET`, `daily/`·`weekly/` 키, SSE-S3 | 확인 완료 |
| 앱 프레임워크 | Spring Boot 3.5.16, 헬스 엔드포인트는 actuator 없이 `GET /`로 확인 | 코드에서 확인 (`build.gradle`에 actuator 없음) |
| 서버 메모리 설정 | `-Xms512m -Xmx1024m` | 확인 완료 (유닛) |

## 3. 인수인계 서버 구성과 저장소 설계 비교

인수인계 내용은 사용자가 전달했다. 검증하지 않았다.

| 항목 | 저장소 기준 | 인수인계 | 상태 |
|---|---|---|---|
| 리전 | `ap-northeast-2` (Variables `AWS_REGION`) | `ap-northeast-2` | 사용자 인수인계 기준 (일치) |
| EC2 이름과 타입 | 저장소 `docs/DEPLOYMENT.md` 2절: t3.medium 권장 | `busan-food-prod`, t4g.small, Ubuntu 24.04 ARM64 | 문서 불일치 (저장소 문서 정정 대상). 인스턴스 변경은 권고하지 않음 (3.1) |
| 루트 볼륨 | 기준 없음 | 20GB | 사용자 인수인계 기준 |
| 데이터 볼륨 | `/data`, UUID 마운트, `nofail` | 30GB, `/data`, `/data/mysql` | 사용자 인수인계 기준. 저장소 설계와 일치. 실제 fstab·drop-in은 운영자 확인 필요 |
| MySQL 설치 위치 | `/data/mysql`, `RequiresMountsFor` drop-in | `/data/mysql` | 일치 (경로). drop-in 존재는 운영자 확인 필요 |
| Elastic IP | 기준 없음 | 사용 | 사용자 인수인계 기준 |
| 인바운드 허용 | 80, 443 (3306, 8080 비공개) | 80, 443만, SSH 22와 3306 차단 | 일치 (확인 완료, 문서 기준). 실제 보안 그룹은 운영자 확인 필요 |
| 관리 접근 | SSM 우선, SSH는 필요 시 IP 한 개 | SSM 사용 | 일치 (사용자 인수인계 기준) |
| 서비스명 | `busan-local-food` | `busan-food` | **불일치** |
| 서비스 파일 | `/etc/systemd/system/busan-local-food.service` | `busan-food.service` (추정) | **불일치** |
| 환경 파일 | `/etc/busan-local-food/app.env` | `/etc/busan-food/app.env` | **불일치** |
| 배포 스크립트 | `/opt/busan-local-food/bin/deploy.sh` | `/usr/local/bin/busan-deploy` | **불일치** |
| 스크립트 인자 | `<git-sha> <sha256>` | `<s3-key> [health-path]` | **불일치**. 서버 쪽 SHA 검증 존재 여부 불명 |
| 아티팩트 경로 | 배포 전용 버킷의 `releases/<sha>.jar` | 앱 버킷의 `deploy/<sha>.jar` | **불일치**. T22 결정과 다름 (3.2 참고) |
| 헬스 경로 | `/` | `/actuator/health` | **불일치**. 프로젝트에 actuator 없음 (코드에서 확인). 배포가 실패하거나 롤백된다 |
| 롤백 기능 | 있음 | 확인 안 됨 | 운영자 확인 필요 |
| 백업 스크립트 | `backup-mysql.sh` (별도 백업 버킷) | `/usr/local/bin/busan-db-backup` | 운영자 확인 필요. 이름과 위치가 다르다 |
| Nginx | 80 → 127.0.0.1:8080, `client_max_body_size 6m` | 80 → 127.0.0.1:8080 | 경로는 일치. 업로드 용량 설정은 운영자 확인 필요 |
| 앱 버킷과 백업 버킷 분리 | 배포 아티팩트, 백업, 이미지 버킷 분리 (T22 결정 완료) | 앱 버킷과 백업 버킷 분리. 배포 아티팩트 경로는 앱 버킷의 `deploy/` | 앱과 백업은 분리 일치 (인수인계 기준). 아티팩트는 T22와 **불일치**. 전용 버킷 생성은 대기 중 (3.2) |

### 3.1 인스턴스 메모리 (운영 리스크)

- 인수인계된 EC2는 t4g.small이다. 메모리는 일반적으로 2GiB다 (AWS 공식 사양).
- 같은 서버에 MySQL 8과 Spring Boot JVM을 함께 둔다. 앱 JVM은 `-Xmx1024m`이다. MySQL과 OS 여유를 합치면 메모리가 빠듯할 수 있다. 실제 메모리 사용량은 측정하지 않았다 (미검증).
- 이 문서는 인스턴스 변경이나 추가 리소스 생성을 권고하지 않는다. 저장소 쪽 설정(JVM 힙 크기 등)을 운영자가 판단할 수 있는 항목으로만 기록한다.
- 상태: 운영자 확인 필요, 미검증.

### 3.2 T22 전용 아티팩트 버킷

- **결정 상태: 결정 완료.** 배포 아티팩트는 전용 S3 버킷에 둔다. 이미지 버킷과 백업 버킷을 재사용하지 않는다. 비공개 버킷과 SSE-S3를 쓴다. GitHub Actions는 `releases/`에만 업로드하고, EC2는 `releases/`에서만 다운로드한다. 실제 버킷은 사용자가 AWS에서 직접 만든다.
- **실제 생성 상태: 생성 대기.** 전용 버킷이 생성되었는지는 이 감사에서 확인하지 않았다 (미검증). 생성 완료 전에는 `DEPLOY_ARTIFACT_BUCKET`을 입력할 수 없다.
- **인수인계 상태와의 차이**: 사용자 인수인계에서 아티팩트 경로는 앱 버킷의 `deploy/`다. 이는 T22 결정과 다르다. 이 항목은 "사용할지 선택"하는 문제가 아니라, 전용 버킷 생성 후 경로를 `releases/`로 옮기는 정렬 작업이다.
- 상태: 결정 완료, 버킷 생성 대기, 인수인계 경로 정렬 필요.

### 3.3 Free 플랜과 비용 (미검증)

- 사용자 결정: AWS Free 플랜을 유지한다. 유료 플랜 전환은 전제로 하지 않는다.
- 실제 청구 콘솔에서 과금 상태를 확인하기 전까지 비용 관련 내용은 모두 미검증이다.
- 이 감사는 RDS, NAT Gateway, Load Balancer, Route 53 같은 추가 리소스를 권고하지 않는다.

## 4. S3와 IAM 권한 비교

| 권한 | 저장소 기준 | 인수인계 | 상태 |
|---|---|---|---|
| GitHub 배포 역할 업로드 | 아티팩트 버킷 `releases/*` `s3:PutObject`만 | 정책 경로 `deploy/*` | **불일치** (정책 내용은 운영자 확인 필요) |
| GitHub 배포 역할 읽기·삭제 | 없음 | 확인 안 됨 | 운영자 확인 필요 |
| EC2 역할 다운로드 | 아티팩트 버킷 `releases/*` `s3:GetObject` | 확인 안 됨 | **미검증** |
| EC2 역할 이미지 버킷 | `AWS_S3_BUCKET/*` 객체 Put·Delete·Get | 확인 안 됨 | 운영자 확인 필요 |
| EC2 역할 백업 버킷 | `daily/*`, `weekly/*` Put·Get·List | 확인 안 됨 | 운영자 확인 필요 |
| EC2 역할 SSM | `AmazonSSMManagedInstanceCore` | SSM 관리 사용 (정책 이름은 미확인) | 운영자 확인 필요 |
| GitHub OIDC 신뢰 정책 | sub = `repo:keosin6/busan-local-food:ref:refs/heads/main` | 확인 안 됨 | 운영자 확인 필요 |
| Elastic Beanstalk 관련 역할·버킷 | 저장소와 무관 | 기존 자원 | 변경하지 않음 (감사 대상 아님) |

## 5. GitHub 설정 (Repository Variables)

| 이름 | 저장소 기준 | 상태 |
|---|---|---|
| `AWS_REGION` | `ap-northeast-2` | 입력 대기 (사용자 인수인계 기준) |
| `AWS_DEPLOY_ROLE_ARN` | GitHub OIDC 배포 역할 ARN | 입력 대기. 신뢰 정책 확인 필요 |
| `DEPLOY_ARTIFACT_BUCKET` | 전용 아티팩트 버킷 이름 (T22 결정 완료) | 입력 대기. 버킷 생성 후 입력 (3.2) |
| `EC2_INSTANCE_ID` | 인스턴스 ID | 입력 대기 |

Secrets에는 AWS 키를 넣지 않는다. 운영 환경변수(DB 비밀번호, JWT, OAuth 값)는 서버 `app.env`에만 둔다.

## 6. 첫 배포 전에 반드시 해결할 항목 (우선순위 순)

1. **헬스 경로 불일치**: 서버 스크립트가 `/actuator/health`를 쓰면 배포가 실패한다. `/`로 고쳐야 한다. 서버 측 설정 변경이므로 승인이 필요하다.
2. **배포 스크립트 불일치**: 서버는 `busan-deploy`, 저장소는 `deploy.sh`다. 서버에 `deploy.sh`를 설치하거나, 기존 `busan-deploy`가 SHA 검증과 자동 롤백을 하는지 확인해야 한다. 결정이 필요하다.
3. **서비스명 불일치**: `busan-food`와 `busan-local-food`. 서비스를 멈추는 순서를 정해야 한다. 이름을 바꾸는 작업은 승인 뒤에 한다.
4. **아티팩트 경로와 IAM**: `deploy/*`를 `releases/*`로 옮기고 GitHub 역할과 EC2 역할 정책을 맞춘다. 기존 정책은 먼저 추가만 하고, 검증 후 제거한다.
5. **T22 버킷 생성 확인**: 전용 아티팩트 버킷이 생성되었는지 확인한다 (결정은 완료). 생성 전에는 `DEPLOY_ARTIFACT_BUCKET`을 입력하지 않는다.
6. **메모리 확인**: 실제 메모리 사용량을 운영자가 확인한다 (3.1). 인스턴스 변경은 권고하지 않는다.
7. **OIDC 신뢰 정책**: sub 조건이 `main` 브랜치인지 확인.
8. **백업 스크립트 확인**: `busan-db-backup`이 저장소의 백업 정책(보관 기간, SSE, 버킷 분리)과 같은지 확인.
9. **Nginx 업로드 용량**: `client_max_body_size 6m`이 서버에 있는지 확인. 없으면 이미지 업로드가 막힌다.

## 7. 읽기 전용 확인 명령

서버 (SSM 세션 또는 콘솔)에서 실행한다. 변경 명령은 없다.

**출력 원칙**: 배포 스크립트 내용, 환경 파일 값, 비밀번호, 토큰은 터미널에 출력하지 않는다. 아래 명령은 파일의 존재, 키 이름, 키워드 포함 여부만 보여 준다. 명령 결과를 그대로 저장소에 붙여 넣지 않는다.

```bash
# 서비스 상태 (유닛 파일 본문은 출력하지 않고 경로와 상태만 본다)
systemctl list-units --type=service --all | grep -i busan
for svc in busan-food busan-local-food; do
  echo "== $svc"
  systemctl show "$svc" -p FragmentPath -p UnitFileState -p ActiveState 2>/dev/null
  systemctl show "$svc" -p DropInPaths 2>/dev/null
done

# 유닛의 실행 파일 경로와 환경 파일 경로만 본다 (인자 전체는 출력하지 않는다)
for f in /etc/systemd/system/busan-food.service /etc/systemd/system/busan-local-food.service; do
  [ -r "$f" ] || continue
  echo "== $f"
  grep -oE '^(User|WorkingDirectory|EnvironmentFile)=[^ ]+' "$f"
  grep -oE '^ExecStart=[^ ]+' "$f"
done

# 배포 스크립트: 존재 여부와 파일 종류만 본다 (본문 출력 금지)
ls -l /usr/local/bin/busan-deploy /usr/local/bin/busan-db-backup 2>/dev/null
file -b /usr/local/bin/busan-deploy 2>/dev/null
ls -l /opt/busan-local-food/bin 2>/dev/null

# 배포 스크립트 기능 확인: 키워드 포함 여부만 출력한다 (줄 내용은 출력하지 않는다).
# 키워드 포함은 참고 신호일 뿐이다. SHA-256 검증, 헬스 경로, 자동 롤백의 실제 동작은 운영자가 스크립트 본문을 안전한 환경에서 직접 읽어 판단한다.
SCRIPT=/usr/local/bin/busan-deploy
if [ -r "$SCRIPT" ]; then
  for k in sha256 rollback 롤백 /actuator/health; do
    if grep -qF -- "$k" "$SCRIPT" 2>/dev/null; then echo "키워드 [$k]: 포함"; else echo "키워드 [$k]: 없음"; fi
  done
else
  echo "스크립트 읽기 불가 또는 없음"
fi

# 환경 파일: 키 이름만 출력한다 (값은 출력하지 않는다)
for f in /etc/busan-food/app.env /etc/busan-local-food/app.env /etc/busan-local-food/deploy.env; do
  [ -r "$f" ] || { echo "== $f: 없음 또는 읽기 불가"; continue; }
  echo "== $f 의 키 이름"
  grep -oE '^[A-Za-z_][A-Za-z0-9_]*=' "$f" | sed 's/=$//'
done

# 데이터 볼륨과 MySQL (본문 출력 없이 마운트와 유닛 경로만 본다)
findmnt /data
ls -la /data/mysql 2>/dev/null | head -n 5
systemctl show mysql -p FragmentPath -p DropInPaths 2>/dev/null
ls /etc/systemd/system/mysql.service.d/ 2>/dev/null

# Nginx (설정 전체 대신 관련 지시어만 본다)
sudo nginx -T 2>/dev/null | grep -E 'listen|proxy_pass|client_max_body_size' | cut -c1-120

# 헬스 경로 (읽기 요청, 상태 코드만 출력)
curl -s -o /dev/null -w 'GET / : %{http_code}\n' --max-time 5 http://127.0.0.1:8080/
curl -s -o /dev/null -w 'GET /actuator/health : %{http_code}\n' --max-time 5 http://127.0.0.1:8080/actuator/health
```

IAM과 EC2 (읽기 전용, 리소스 이름은 실제 값으로 바꾼다. 출력에는 계정 식별자가 포함되므로 저장소에 붙여 넣지 않는다)

```bash
aws iam get-role --role-name <배포 역할 이름> --query 'Role.AssumeRolePolicyDocument'
aws iam list-role-policies --role-name <배포 역할 이름>
aws iam list-attached-role-policies --role-name <배포 역할 이름>
aws iam get-role-policy --role-name <배포 역할 이름> --policy-name <정책명>
aws iam list-attached-role-policies --role-name <EC2 역할 이름>
aws iam list-role-policies --role-name <EC2 역할 이름>
aws ec2 describe-instances --instance-ids <인스턴스 ID> \
  --query 'Reservations[].Instances[].[InstanceType,IamInstanceProfile.Arn]' --output text
aws s3api get-bucket-policy-status --bucket <아티팩트 버킷>
aws s3api get-public-access-block --bucket <아티팩트 버킷>
```

## 8. 운영자가 직접 확인해야 하는 항목

- 서버의 실제 서비스 파일, 배포 스크립트, 환경 파일 키 목록 (7절 명령)
- `busan-deploy`가 SHA 검사와 자동 롤백을 하는지, 헬스 경로를 어떻게 쓰는지
- GitHub 배포 역할과 EC2 역할의 실제 정책 내용
- OIDC 신뢰 정책의 sub 조건
- 데이터 볼륨의 fstab 항목과 MySQL drop-in 존재 여부
- Nginx의 업로드 용량 설정
- 백업 스크립트의 보관 기간, 암호화, 버킷 분리
- 청구 콘솔의 과금 상태 (미검증)
- 인스턴스 메모리 크기

## 9. 안전한 첫 배포 순서

1. **읽기 확인** (7절): 서버와 IAM의 실제 상태를 기록한다. 변경은 하지 않는다.
2. **결정 확인**: T22는 결정 완료이므로 전용 버킷 생성 여부만 확인한다. 헬스 경로와 배포 스크립트 방향(`busan-deploy` 유지 또는 `deploy.sh` 설치)은 사용자가 정한다.
3. **IAM 추가** (삭제 없이): EC2 역할에 `releases/*` 다운로드 권한을, GitHub 역할에 `releases/*` 업로드 권한을 추가한다. 기존 `deploy/*` 정책은 유지한다.
4. **서버 준비** (승인 뒤): 헬스 경로를 `/`로 맞추고, 배포 스크립트를 설치한다. 서비스명은 바꾸지 않고 먼저 확인만 한다.
5. **GitHub Variables 입력**: 5절의 4개 값을 입력한다. Secrets에는 넣지 않는다.
6. **드라이런**: 배포 없이 역할 가정, 업로드·다운로드, 스크립트 존재 여부, 헬스 경로 응답을 확인한다.
7. **첫 배포**: 위가 모두 끝난 뒤 사용자 승인을 받아 `workflow_dispatch`로 한 번 실행한다. 실패하면 롤백 결과를 확인한다.
8. **정리**: 검증이 끝난 뒤 `deploy/*` 정책을 제거한다. 서비스명 정렬은 별도 승인 뒤에 한다.

## 10. 확인하지 못한 항목과 미검증 사항

- AWS 콘솔, IAM, EC2, S3에 접근하지 않았다. 모든 AWS 상태는 인수인계 내용이거나 운영자 확인 대상이다.
- 서버의 실제 파일과 설정은 읽지 않았다.
- `busan-deploy`, `busan-db-backup`의 내용은 확인하지 않았다.
- 실제 배포, 헬스 체크, 롤백, 백업, 복구는 실행하지 않았다.
- 실제 OpenRouter 호출은 하지 않았다 (`647f932`, `9206715`).
- 저장소 테스트: 미병합 브랜치는 `9206715` 기준 로컬 격리 MySQL 8.0.46에서 923개 통과, 건너뜀 0, DB 테스트 193개였다 (이 감사에서 다시 실행하지 않음).
