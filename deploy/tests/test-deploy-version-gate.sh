#!/usr/bin/env bash
# SSM 배포 명령(ssm-deploy-command.sh가 만든 것)이 서버의 deploy.sh·check-schema.sh 버전을 확인하고,
# 맞을 때만 배포를 실행하는지 검사한다. 실제 AWS, DB, systemd, root를 쓰지 않는다.
# 실행: bash deploy/tests/test-deploy-version-gate.sh
#
# 서버 상태는 임시 디렉터리에 만든다. 생성된 명령은 /bin/sh 로 실행한다 (SSM과 같은 셸).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPTS="$HERE/../scripts"
GEN="$SCRIPTS/ssm-deploy-command.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

SHA="1234567890abcdef1234567890abcdef12345678"
SECRET="SECRET_PW_VALUE_versiongate"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL - $1"; }
check() { if [ "$2" -eq 0 ]; then ok "$1"; else bad "$1"; fi; }

# ---- 구버전 deploy.sh 만들기: 최신 파일에서 스키마 게이트 블록과 버전 식별자만 걷어낸다 ----
OLD_DEPLOY="$WORK/fixtures/deploy-before-gate.sh"
mkdir -p "$WORK/fixtures"
python3 - "$SCRIPTS/deploy.sh" "$OLD_DEPLOY" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding='utf-8').read().split('\n')
out, skipping = [], False
for line in lines:
    if line.startswith('# ---- 1a.'):
        skipping = True
    if skipping and line.startswith('mkdir -p "$RELEASES"'):
        skipping = False
    if skipping or line.startswith('SCRIPT_VERSION=') or line.startswith('# 스크립트 버전 식별자') \
       or 'SCRIPT_VERSION' in line or '배포 스크립트 버전' in line or '배포 스크립트 버전:' in line:
        continue
    out.append(line)
open(dst, 'w', encoding='utf-8').write('\n'.join(out))
PY
grep -q "CHECK_SCRIPT=" "$OLD_DEPLOY" && { echo "구버전 픽스처 생성 실패"; exit 1; }
bash -n "$OLD_DEPLOY" || { echo "구버전 픽스처 문법 오류"; exit 1; }
cmp -s "$OLD_DEPLOY" "$SCRIPTS/deploy.sh" && { echo "구버전 픽스처가 최신과 같다"; exit 1; }

# ---- 가짜 명령 ----
mkdir -p "$WORK/fake" "$WORK/store" "$WORK/app/releases" "$WORK/etc" "$WORK/logs"
printf 'new-jar-bytes' > "$WORK/store/$SHA.jar"
JAR_SHA="$(sha256sum "$WORK/store/$SHA.jar" | cut -d' ' -f1)"
printf 'DEPLOY_ARTIFACT_BUCKET=test-bucket\n' > "$WORK/etc/deploy.env"
printf 'DB_URL=jdbc:mysql://127.0.0.1:3306/busan_local_food?sslMode=REQUIRED\nDB_USERNAME=busan_app\nDB_PASSWORD=%s\n' "$SECRET" > "$WORK/etc/app.env"

cat > "$WORK/fake/id" <<'STUB'
#!/usr/bin/env bash
echo 0
STUB
cat > "$WORK/fake/chown" <<'STUB'
#!/usr/bin/env bash
exit 0
STUB
cat > "$WORK/fake/aws" <<'STUB'
#!/usr/bin/env bash
echo "aws $*" >> "$WORK/logs/calls.log"
cp "$WORK/store/$(basename "$3")" "$4"
STUB
cat > "$WORK/fake/systemctl" <<'STUB'
#!/usr/bin/env bash
echo "systemctl $*" >> "$WORK/logs/calls.log"
exit 0
STUB
cat > "$WORK/fake/curl" <<'STUB'
#!/usr/bin/env bash
echo 200
STUB
cat > "$WORK/fake/mysql" <<'STUB'
#!/usr/bin/env bash
echo "mysql called" >> "$WORK/logs/mysql.log"
[ "${FAKE_FAIL:-0}" = "1" ] && { echo "ERROR 2003 (fake)" >&2; exit 1; }
echo "${FAKE_COUNT:-1}"
STUB
chmod +x "$WORK/fake/"*

export WORK PATH="$WORK/fake:$PATH"
export BUSAN_APP_DIR="$WORK/app" BUSAN_DEPLOY_ENV="$WORK/etc/deploy.env" BUSAN_APP_ENV="$WORK/etc/app.env"
export BUSAN_HEALTH_URL="http://127.0.0.1:8080/" BUSAN_HEALTH_ATTEMPTS=2 BUSAN_HEALTH_INTERVAL=0

# 서버 bin 디렉터리를 만든다. $1 = deploy.sh 원본, $2 = check-schema.sh 원본 ("" 이면 파일 없음)
install_bin() {
  rm -rf "$WORK/inst" && mkdir -p "$WORK/inst/bin"
  cp "$1" "$WORK/inst/bin/deploy.sh" && chmod 755 "$WORK/inst/bin/deploy.sh"
  if [ -n "$2" ]; then cp "$2" "$WORK/inst/bin/check-schema.sh"; chmod 755 "$WORK/inst/bin/check-schema.sh"; fi
}
reset_app() {
  rm -f "$WORK/logs/"* "$WORK/app/releases/"*.jar "$WORK/app/current.jar" "$WORK/app/current.jar.tmp"
  printf 'old-jar-bytes' > "$WORK/app/releases/old.jar"
  ln -sfn "$WORK/app/releases/old.jar" "$WORK/app/current.jar"
}
# 생성된 명령을 /bin/sh 로 실행한다. 출력은 $WORK/logs/out.log 에 남긴다.
run_cmd() { # $1 = FAKE_COUNT, $2 = FAKE_FAIL
  local cmd
  cmd="$(bash "$GEN" "$WORK/inst/bin" "$SHA" "$JAR_SHA" "$SCRIPTS")" 2>/dev/null || return 99
  FAKE_COUNT="${1:-1}" FAKE_FAIL="${2:-0}" sh -c "$cmd" > "$WORK/logs/out.log" 2>&1
}
untouched() { # 다운로드·재시작·링크 교체가 없었고 기존 JAR가 그대로다
  [ ! -s "$WORK/logs/calls.log" ] || ! grep -q "s3 cp\|systemctl" "$WORK/logs/calls.log" || return 1
  [ "$(readlink -f "$WORK/app/current.jar")" = "$WORK/app/releases/old.jar" ] || return 1
  [ -f "$WORK/app/releases/old.jar" ] || return 1
  [ "$(ls "$WORK/app/releases" | wc -l)" -eq 1 ]
}
has() { grep -q -- "$2" "$1"; }

echo "== 1. 두 스크립트 모두 최신 버전 → 배포 진행"
reset_app; install_bin "$SCRIPTS/deploy.sh" "$SCRIPTS/check-schema.sh"
run_cmd 1; rc=$?
[ "$rc" -eq 0 ]; check "최신 두 스크립트면 종료 코드 0" $?
has "$WORK/logs/calls.log" "s3 cp"; check "배포를 진행하고 아티팩트를 내려받는다" $?
has "$WORK/logs/calls.log" "systemctl restart"; check "배포를 진행하고 서비스를 재시작한다" $?
[[ "$(readlink -f "$WORK/app/current.jar")" == *"${SHA:0:7}.jar" ]]; check "current.jar가 새 JAR를 가리킨다" $?
! grep -q "$SECRET" "$WORK/logs/out.log"; check "출력에 비밀번호가 없다" $?

echo "== 2. check-schema.sh 없음 → 배포 차단"
reset_app; install_bin "$SCRIPTS/deploy.sh" ""
run_cmd 1; rc=$?
[ "$rc" -ne 0 ]; check "점검 스크립트가 없으면 명령이 실패한다" $?
has "$WORK/logs/out.log" "check-schema.sh"; check "사유를 출력한다" $?
untouched; check "기존 JAR와 서비스를 건드리지 않는다" $?

echo "== 3. deploy.sh 구버전 → 배포 차단"
reset_app; install_bin "$OLD_DEPLOY" "$SCRIPTS/check-schema.sh"
run_cmd 1; rc=$?
[ "$rc" -ne 0 ]; check "구버전 deploy.sh면 명령이 실패한다" $?
has "$WORK/logs/out.log" "\[gate\]"; check "구버전이라는 사유를 출력한다" $?
untouched; check "구버전 차단 시 기존 JAR와 서비스를 건드리지 않는다" $?

echo "== 4. deploy.sh 최신이지만 check-schema.sh 실행 불가 → 배포 차단"
reset_app; install_bin "$SCRIPTS/deploy.sh" "$SCRIPTS/check-schema.sh"; chmod -x "$WORK/inst/bin/check-schema.sh"
run_cmd 1; rc=$?
[ "$rc" -ne 0 ]; check "실행 불가 점검 스크립트면 명령이 실패한다" $?
has "$WORK/logs/out.log" "실행할 수 없습니다"; check "실행 불가 사유를 출력한다" $?
untouched; check "실행 불가 차단 시 기존 JAR와 서비스를 건드리지 않는다" $?

echo "== 5. 스키마 누락 → 배포 차단"
reset_app; install_bin "$SCRIPTS/deploy.sh" "$SCRIPTS/check-schema.sh"
run_cmd 0; rc=$?
[ "$rc" -eq 5 ]; check "스키마 누락이면 종료 코드 5" $?
untouched; check "스키마 누락 차단 시 기존 JAR와 서비스를 건드리지 않는다" $?
! grep -q "$SECRET" "$WORK/logs/out.log"; check "스키마 누락 출력에 비밀번호가 없다" $?

echo "== 6. DB 접속 실패 → 배포 차단"
reset_app; install_bin "$SCRIPTS/deploy.sh" "$SCRIPTS/check-schema.sh"
run_cmd 1 1; rc=$?
[ "$rc" -eq 6 ]; check "DB 접속 실패면 종료 코드 6" $?
untouched; check "DB 접속 실패 차단 시 기존 JAR와 서비스를 건드리지 않는다" $?
! grep -q "$SECRET" "$WORK/logs/out.log"; check "접속 실패 출력에 비밀번호가 없다" $?

echo "== 7. 내용만 다른 check-schema.sh (같은 이름, 다른 바이트) → 배포 차단"
reset_app; install_bin "$SCRIPTS/deploy.sh" "$SCRIPTS/check-schema.sh"
echo "# local edit" >> "$WORK/inst/bin/check-schema.sh"
run_cmd 1; rc=$?
[ "$rc" -ne 0 ]; check "해시가 다르면 실행 파일이 있어도 차단한다" $?
untouched; check "해시 불일치 차단 시 기존 JAR와 서비스를 건드리지 않는다" $?

echo "== 8. 생성 스크립트 입력 검사"
out="$(bash "$GEN" "relative/bin" "$SHA" "$JAR_SHA" "$SCRIPTS" 2>/dev/null)"; rc=$?
[ "$rc" -ne 0 ] && [ -z "$out" ]; check "상대 경로 bin 디렉터리는 거부하고 명령을 내지 않는다" $?
out="$(bash "$GEN" "$WORK/inst/bin" "not-a-sha" "$JAR_SHA" "$SCRIPTS" 2>/dev/null)"; rc=$?
[ "$rc" -ne 0 ] && [ -z "$out" ]; check "잘못된 git sha는 거부한다" $?
out="$(bash "$GEN" "$WORK/inst/bin" "$SHA" "short" "$SCRIPTS" 2>/dev/null)"; rc=$?
[ "$rc" -ne 0 ] && [ -z "$out" ]; check "잘못된 jar sha256은 거부한다" $?
bash "$GEN" "$WORK/inst/bin" "$SHA" "$JAR_SHA" "$SCRIPTS" 2>/dev/null | sh -n; check "생성된 명령은 /bin/sh 문법이다" $?

echo "결과: 통과 $PASS, 실패 $FAIL"
[ "$FAIL" -eq 0 ]
