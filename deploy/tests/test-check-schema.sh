#!/usr/bin/env bash
# check-schema.sh 를 가짜 mysql 로 검사한다. 실제 DB에는 접속하지 않는다.
# 실행: bash deploy/tests/test-check-schema.sh
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="$HERE/../scripts/check-schema.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin"

PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL - $1"; }

# 가짜 mysql: FAKE_COUNT 값을 출력하거나, FAKE_FAIL=1 이면 접속 실패로 끝난다.
cat > "$WORK/bin/mysql" <<'FAKE'
#!/usr/bin/env bash
[ "${FAKE_FAIL:-0}" = "1" ] && { echo "ERROR 2003" >&2; exit 1; }
echo "${FAKE_COUNT:-0}"
FAKE
chmod +x "$WORK/bin/mysql"

run() { # $1 = FAKE_COUNT, $2 = FAKE_FAIL
  env PATH="$WORK/bin:$PATH" DB_CHECK_NAME=busan_local_food_test DB_CHECK_USER=check \
      FAKE_COUNT="$1" FAKE_FAIL="${2:-0}" bash "$SCRIPT" 2>&1
}

out="$(run 1)"; rc=$?
[ "$rc" -eq 0 ] && echo "$out" | grep -q "통과"; [ $? -eq 0 ] && ok "컬럼이 있으면 통과(0)" || bad "컬럼이 있으면 통과(0)"

out="$(run 0)"; rc=$?
[ "$rc" -eq 1 ] && echo "$out" | grep -q "restaurant.kakao_place_id" && echo "$out" | grep -q "009"; [ $? -eq 0 ] && ok "컬럼이 없으면 누락(1)과 SQL 009 안내" || bad "컬럼이 없으면 누락(1)과 SQL 009 안내"

out="$(run 0 1)"; rc=$?
[ "$rc" -eq 2 ]; [ $? -eq 0 ] && ok "DB 접속 실패는 2로 구분" || bad "DB 접속 실패는 2로 구분"

out="$(env -u DB_CHECK_NAME PATH="$WORK/bin:$PATH" bash "$SCRIPT" 2>&1)"; rc=$?
[ "$rc" -ne 0 ]; [ $? -eq 0 ] && ok "DB 이름이 없으면 실행하지 않는다" || bad "DB 이름이 없으면 실행하지 않는다"

out="$(run 1)"
echo "$out" | grep -q "MYSQL_PWD\|password" && bad "출력에 비밀번호 관련 값이 없다" || ok "출력에 비밀번호 관련 값이 없다"

echo "결과: 통과 $PASS, 실패 $FAIL"
[ "$FAIL" -eq 0 ]
