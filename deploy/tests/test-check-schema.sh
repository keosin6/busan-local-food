#!/usr/bin/env bash
# check-schema.sh 를 가짜 mysql 로 검사한다. 실제 DB에는 접속하지 않는다.
# 실행: bash deploy/tests/test-check-schema.sh
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="$HERE/../scripts/check-schema.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin"
SECRET="SECRET_PW_VALUE_9f8e7d"

PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL - $1"; }
check() { if [ "$2" -eq 0 ]; then ok "$1"; else bad "$1"; fi; }

# 가짜 mysql: 인자를 기록하고(비밀번호는 기록하지 않음), FAKE_COUNT 를 출력하거나 FAKE_FAIL=1 이면 접속 실패.
cat > "$WORK/bin/mysql" <<'FAKE'
#!/usr/bin/env bash
echo "args: $*" >> "$WORK/mysql_args.log"
echo "pwd_passed: ${MYSQL_PWD:+yes}" >> "$WORK/mysql_args.log"
[ "${FAKE_FAIL:-0}" = "1" ] && { echo "ERROR 2003" >&2; exit 1; }
echo "${FAKE_COUNT:-0}"
FAKE
chmod +x "$WORK/bin/mysql"

write_app_env() { # $1 = DB_URL 값
  printf 'DB_URL=%s\nDB_USERNAME=busan_app\nDB_PASSWORD=%s\n' "$1" "$SECRET" > "$WORK/app.env"
}
write_app_env 'jdbc:mysql://127.0.0.1:3306/busan_local_food?characterEncoding=UTF-8&sslMode=REQUIRED'

run_app_env() { # $1 = FAKE_COUNT, $2 = FAKE_FAIL
  rm -f "$WORK/mysql_args.log"
  env -i PATH="$WORK/bin:/usr/bin:/bin" WORK="$WORK" BUSAN_APP_ENV="$WORK/app.env" \
      FAKE_COUNT="$1" FAKE_FAIL="${2:-0}" bash "$SCRIPT" 2>&1
}

echo "== 접속 정보는 app.env에서 읽는다"
out="$(run_app_env 1)"; rc=$?
[ "$rc" -eq 0 ]; check "컬럼이 있으면 종료 코드 0" $?
echo "$out" | grep -q "통과"; check "통과 메시지를 출력한다" $?
grep -q "args: .*-h 127.0.0.1 .*-u busan_app busan_local_food" "$WORK/mysql_args.log"; check "app.env의 호스트·사용자·DB 이름을 쓴다" $?
grep -q "pwd_passed: yes" "$WORK/mysql_args.log"; check "비밀번호는 MYSQL_PWD로 넘긴다" $?
! grep -q "$SECRET" "$WORK/mysql_args.log"; check "mysql 인자에 비밀번호가 들어가지 않는다" $?
! echo "$out" | grep -q "$SECRET"; check "출력에 비밀번호가 없다" $?

out="$(run_app_env 0)"; rc=$?
[ "$rc" -eq 1 ]; check "컬럼이 없으면 종료 코드 1" $?
echo "$out" | grep -q "restaurant.kakao_place_id" && echo "$out" | grep -q "009"; check "누락 컬럼과 수동 SQL 009를 안내한다" $?
! echo "$out" | grep -q "$SECRET"; check "누락 시 출력에 비밀번호가 없다" $?

out="$(run_app_env 1 1)"; rc=$?
[ "$rc" -eq 2 ]; check "접속 실패는 종료 코드 2" $?
! echo "$out" | grep -q "$SECRET"; check "접속 실패 시 출력에 비밀번호가 없다" $?

echo "== 포트와 DB_URL 형식"
write_app_env 'jdbc:mysql://db.internal:3307/busan_local_food?sslMode=REQUIRED'
run_app_env 1 >/dev/null; grep -q -- "-h db.internal -P 3307" "$WORK/mysql_args.log"; check "포트가 있으면 -P로 넘긴다" $?
write_app_env 'postgres://nope'
out="$(run_app_env 1)"; rc=$?
[ "$rc" -eq 3 ]; check "DB_URL 형식이 틀리면 종료 코드 3" $?

echo "== 접속 정보 없음"
rm -f "$WORK/app.env"
out="$(run_app_env 1)"; rc=$?
[ "$rc" -eq 3 ]; check "app.env가 없으면 종료 코드 3" $?

echo "== 직접 지정 모드 (테스트·다른 환경)"
write_app_env 'jdbc:mysql://127.0.0.1:3306/busan_local_food?sslMode=REQUIRED'
out="$(env -i PATH="$WORK/bin:/usr/bin:/bin" WORK="$WORK" BUSAN_APP_ENV="$WORK/none.env" \
  DB_CHECK_NAME=busan_local_food_test DB_CHECK_USER=check MYSQL_PWD=x FAKE_COUNT=1 bash "$SCRIPT" 2>&1)"; rc=$?
[ "$rc" -eq 0 ]; check "DB_CHECK_* 로 직접 지정할 수 있다" $?

echo "결과: 통과 $PASS, 실패 $FAIL"
[ "$FAIL" -eq 0 ]
