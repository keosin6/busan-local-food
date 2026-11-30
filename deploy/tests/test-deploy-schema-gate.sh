#!/usr/bin/env bash
# deploy.sh 의 배포 전 스키마 점검 게이트를 검사한다. 실제 AWS, systemd, DB, root 권한을 쓰지 않는다.
# 실행: bash deploy/tests/test-deploy-schema-gate.sh
#
# 검사 항목: 컬럼 존재(통과), 컬럼 누락(차단), DB 접속 실패(차단), app.env 없음(차단),
#            점검 스크립트 없음(차단), 세 차단 경우에 다운로드·재시작·링크 교체가 없었는지,
#            비밀번호 미출력. SSM 실패 처리는 test-ssm-wait.sh 가 검사한다.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPTS="$HERE/../scripts"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

SECRET="SECRET_PW_VALUE_0a1b2c3d"
SHA="1234567890abcdef1234567890abcdef12345678"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL - $1"; }
check() { if [ "$2" -eq 0 ]; then ok "$1"; else bad "$1"; fi; }

mkdir -p "$WORK/bin" "$WORK/store" "$WORK/app/releases" "$WORK/etc"
printf 'new-jar-bytes' > "$WORK/store/$SHA.jar"
EXPECTED_SHA256="$(sha256sum "$WORK/store/$SHA.jar" | cut -d' ' -f1)"
printf 'old-jar-bytes' > "$WORK/app/releases/old.jar"
ln -sfn "$WORK/app/releases/old.jar" "$WORK/app/current.jar"
printf 'DEPLOY_ARTIFACT_BUCKET=test-bucket\n' > "$WORK/etc/deploy.env"
printf 'DB_URL=jdbc:mysql://127.0.0.1:3306/busan_local_food?characterEncoding=UTF-8&sslMode=REQUIRED\nDB_USERNAME=busan_app\nDB_PASSWORD=%s\n' "$SECRET" > "$WORK/etc/app.env"

# ---- 가짜 명령 ----
cat > "$WORK/bin/id" <<'STUB'
#!/usr/bin/env bash
echo 0
STUB
cat > "$WORK/bin/aws" <<'STUB'
#!/usr/bin/env bash
echo "aws $*" >> "$WORK/calls.log"
src="$3"; dst="$4"
cp "$FAKE_STORE/$(basename "$src")" "$dst"
STUB
cat > "$WORK/bin/systemctl" <<'STUB'
#!/usr/bin/env bash
echo "systemctl $*" >> "$WORK/calls.log"
exit 0
STUB
# 그룹 busan 은 테스트 환경에 없다. 소유권 변경은 검사 대상이 아니므로 성공으로 둔다.
cat > "$WORK/bin/chown" <<'STUB'
#!/usr/bin/env bash
exit 0
STUB
cat > "$WORK/bin/curl" <<'STUB'
#!/usr/bin/env bash
echo 200
STUB
# 가짜 mysql: 받은 인자는 기록하되 비밀번호는 기록하지 않는다. MYSQL_PWD 가 있는지만 적는다.
cat > "$WORK/bin/mysql" <<'STUB'
#!/usr/bin/env bash
echo "mysql $*" >> "$WORK/mysql_calls.log"
echo "MYSQL_PWD_PASSED=${MYSQL_PWD:+yes}" >> "$WORK/mysql_calls.log"
[ "${FAKE_FAIL:-0}" = "1" ] && { echo "ERROR 2003 (fake)" >&2; exit 1; }
echo "${FAKE_COUNT:-1}"
STUB
chmod +x "$WORK/bin/"*

export PATH="$WORK/bin:$PATH" FAKE_STORE="$WORK/store" WORK
export BUSAN_APP_DIR="$WORK/app" BUSAN_DEPLOY_ENV="$WORK/etc/deploy.env" BUSAN_APP_ENV="$WORK/etc/app.env"
export BUSAN_HEALTH_URL="http://127.0.0.1:8080/" BUSAN_HEALTH_ATTEMPTS=2 BUSAN_HEALTH_INTERVAL=0

reset_state() {
  rm -f "$WORK/calls.log" "$WORK/mysql_calls.log" "$WORK/out.log"
  rm -f "$WORK/app/releases/"2*.jar "$WORK/app/tmp/"* 2>/dev/null
  ln -sfn "$WORK/app/releases/old.jar" "$WORK/app/current.jar"
}
current_target() { readlink -f "$WORK/app/current.jar"; }
no_side_effects() { # 다운로드·재시작·링크 교체가 전혀 없었다
  [ ! -s "$WORK/calls.log" ] && [ "$(current_target)" = "$WORK/app/releases/old.jar" ]
}
secret_leaked() { grep -rqF "$SECRET" "$WORK/out.log" "$WORK/mysql_calls.log" 2>/dev/null; }

echo "== 컬럼이 있으면 통과하고 배포가 진행된다"
reset_state
FAKE_COUNT=1 bash "$SCRIPTS/deploy.sh" "$SHA" "$EXPECTED_SHA256" > "$WORK/out.log" 2>&1; rc=$?
[ "$rc" -eq 0 ]; check "통과 시 종료 코드 0" $?
grep -q "s3 cp" "$WORK/calls.log" 2>/dev/null; check "통과 시 아티팩트를 내려받는다" $?
grep -q "systemctl restart" "$WORK/calls.log" 2>/dev/null; check "통과 시 서비스를 재시작한다" $?
[[ "$(current_target)" == *"${SHA:0:7}.jar" ]]; check "통과 시 current.jar가 새 JAR를 가리킨다" $?
grep -q "busan_app\|-u busan_app" "$WORK/mysql_calls.log"; check "접속 정보는 app.env의 DB_USERNAME을 쓴다" $?
grep -q "MYSQL_PWD_PASSED=yes" "$WORK/mysql_calls.log"; check "비밀번호는 MYSQL_PWD로만 넘긴다" $?
secret_leaked; [ $? -ne 0 ]; check "통과 시에도 비밀번호가 출력되지 않는다" $?

echo "== 컬럼이 없으면 차단하고 아무것도 바꾸지 않는다"
reset_state
FAKE_COUNT=0 bash "$SCRIPTS/deploy.sh" "$SHA" "$EXPECTED_SHA256" > "$WORK/out.log" 2>&1; rc=$?
[ "$rc" -eq 5 ]; check "누락 시 종료 코드 5" $?
no_side_effects; check "누락 시 다운로드·재시작·링크 교체가 없다 (기존 버전 유지)" $?
grep -q "누락\|스키마 점검 실패" "$WORK/out.log"; check "누락 사유를 출력한다" $?
secret_leaked; [ $? -ne 0 ]; check "누락 시에도 비밀번호가 출력되지 않는다" $?

echo "== DB 접속이 실패하면 차단하고 아무것도 바꾸지 않는다"
reset_state
FAKE_FAIL=1 bash "$SCRIPTS/deploy.sh" "$SHA" "$EXPECTED_SHA256" > "$WORK/out.log" 2>&1; rc=$?
[ "$rc" -eq 6 ]; check "접속 실패 시 종료 코드 6" $?
no_side_effects; check "접속 실패 시 다운로드·재시작·링크 교체가 없다" $?
secret_leaked; [ $? -ne 0 ]; check "접속 실패 시에도 비밀번호가 출력되지 않는다" $?

echo "== 접속 정보를 찾을 수 없으면 차단한다"
reset_state
BUSAN_APP_ENV="$WORK/etc/missing.env" FAKE_COUNT=1 bash "$SCRIPTS/deploy.sh" "$SHA" "$EXPECTED_SHA256" > "$WORK/out.log" 2>&1; rc=$?
[ "$rc" -eq 6 ]; check "app.env가 없으면 종료 코드 6" $?
no_side_effects; check "app.env가 없을 때 아무것도 바꾸지 않는다" $?

echo "== 점검 스크립트가 없으면 배포하지 않는다"
reset_state
mkdir -p "$WORK/solo" && cp "$SCRIPTS/deploy.sh" "$WORK/solo/deploy.sh"
FAKE_COUNT=1 bash "$WORK/solo/deploy.sh" "$SHA" "$EXPECTED_SHA256" > "$WORK/out.log" 2>&1; rc=$?
[ "$rc" -eq 5 ]; check "점검 스크립트가 없으면 종료 코드 5" $?
no_side_effects; check "점검 스크립트가 없을 때 아무것도 바꾸지 않는다" $?

echo "== 점검 스크립트는 실행 권한이 있는 파일이어야 한다 (설치 누락 차단)"
reset_state
chmod -x "$WORK/solo/check-schema.sh" 2>/dev/null; cp "$SCRIPTS/check-schema.sh" "$WORK/solo/check-schema.sh"; chmod -x "$WORK/solo/check-schema.sh"
FAKE_COUNT=1 bash "$WORK/solo/deploy.sh" "$SHA" "$EXPECTED_SHA256" > "$WORK/out.log" 2>&1; rc=$?
[ "$rc" -eq 5 ]; check "실행 권한이 없는 점검 스크립트는 차단" $?
no_side_effects; check "실행 권한 없음일 때 아무것도 바꾸지 않는다" $?

echo "== 워크플로 명령: 점검 스크립트가 설치되지 않았으면 배포 명령을 실행하지 않는다"
WF="$HERE/../../.github/workflows/deploy.yml"
grep -q 'test -x /opt/busan-local-food/bin/check-schema.sh && /opt/busan-local-food/bin/deploy.sh' "$WF"; check "SSM 명령은 점검 스크립트 존재를 먼저 확인한다" $?
grep -q 'check-schema.sh' "$HERE/../scripts/setup-ec2.sh"; check "setup-ec2.sh가 점검 스크립트를 bin에 설치한다" $?

echo "결과: 통과 $PASS, 실패 $FAIL"
[ "$FAIL" -eq 0 ]
