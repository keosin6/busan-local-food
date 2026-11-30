#!/usr/bin/env bash
# 배포 전 읽기 전용 스키마 점검. 신규 JAR가 쓰는 컬럼이 운영 DB에 있는지만 확인한다. 아무것도 바꾸지 않는다.
# deploy.sh 가 다운로드 전에 호출한다. 단독 실행도 가능하다 (EC2에서 root로: sudo /opt/busan-local-food/bin/check-schema.sh).
#
# DB 접속 정보: 기본은 앱 환경 파일(/etc/busan-local-food/app.env)의 DB_URL, DB_USERNAME, DB_PASSWORD 이다.
#   파일에서 해당 키만 읽고, 값은 변수에만 담는다. 비밀번호는 MYSQL_PWD로만 넘기고 출력하지 않는다.
#   테스트나 다른 환경에서는 DB_CHECK_NAME, DB_CHECK_USER(, DB_CHECK_HOST, MYSQL_PWD)로 직접 지정할 수 있다.
# 테스트용 덮어쓰기 변수: BUSAN_APP_ENV
#
# 종료 코드: 0 통과, 1 필요한 컬럼 누락, 2 DB 접속 또는 조회 실패, 3 접속 정보를 찾을 수 없음.
set -uo pipefail

# 스크립트 버전 식별자. 배포 명령은 설치된 파일의 SHA-256이 저장소 커밋과 같은지도 확인한다.
SCRIPT_VERSION="schema-gate-2"

APP_ENV="${BUSAN_APP_ENV:-/etc/busan-local-food/app.env}"

# app.env 에서 KEY=값 한 줄만 읽는다. 따옴표를 벗기고 값만 돌려준다. 파일 전체는 source 하지 않는다.
read_app_env() {
  local key="$1" line value
  [ -r "$APP_ENV" ] || return 1
  line="$(grep -m1 -E "^${key}=" "$APP_ENV" || true)"
  [ -n "$line" ] || return 1
  value="${line#*=}"
  value="${value%\"}"; value="${value#\"}"
  value="${value%\'}"; value="${value#\'}"
  printf '%s' "$value"
}

DB_HOST="${DB_CHECK_HOST:-}"
DB_PORT=""
DB_NAME="${DB_CHECK_NAME:-}"
DB_USER="${DB_CHECK_USER:-}"
DB_PASS="${MYSQL_PWD:-}"

if [ -z "$DB_NAME" ] || [ -z "$DB_USER" ]; then
  url="$(read_app_env DB_URL)" || { echo "[schema] 점검 실패: 접속 정보를 읽지 못했습니다(app.env의 DB_URL)."; exit 3; }
  if [[ "$url" =~ ^jdbc:mysql://([^/:?]+)(:([0-9]+))?/([^/?]+) ]]; then
    DB_HOST="${DB_HOST:-${BASH_REMATCH[1]}}"
    DB_PORT="${BASH_REMATCH[3]}"
    DB_NAME="${DB_NAME:-${BASH_REMATCH[4]}}"
  else
    echo "[schema] 점검 실패: DB_URL 형식을 해석하지 못했습니다."
    exit 3
  fi
  if [ -z "$DB_USER" ]; then
    DB_USER="$(read_app_env DB_USERNAME)" || { echo "[schema] 점검 실패: DB_USERNAME이 없습니다."; exit 3; }
  fi
  if [ -z "$DB_PASS" ]; then
    DB_PASS="$(read_app_env DB_PASSWORD)" || { echo "[schema] 점검 실패: DB_PASSWORD가 없습니다."; exit 3; }
  fi
fi
DB_HOST="${DB_HOST:-127.0.0.1}"
[ -n "$DB_USER" ] || { echo "[schema] 점검 실패: DB 사용자가 없습니다."; exit 3; }

# 형식: 테이블.컬럼|이 컬럼을 만드는 수동 SQL. 신규 JAR가 엔티티에서 읽는 컬럼 목록이다.
REQUIRED=(
  "restaurant.kakao_place_id|009_add_restaurant_kakao_place_id.sql"
)

MYSQL_ARGS=(-N -h "$DB_HOST")
[ -n "$DB_PORT" ] && MYSQL_ARGS+=(-P "$DB_PORT")
MYSQL_ARGS+=(-u "$DB_USER" "$DB_NAME")

status=0
for item in "${REQUIRED[@]}"; do
  rest="${item#*|}"
  table="${item%%.*}"
  column="${item#*.}"; column="${column%%|*}"
  count="$(MYSQL_PWD="$DB_PASS" mysql "${MYSQL_ARGS[@]}" -e \
    "SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = '${table}' AND COLUMN_NAME = '${column}'" \
    2>/dev/null)"
  if [ $? -ne 0 ] || ! [[ "$count" =~ ^[0-9]+$ ]]; then
    echo "[schema] 점검 실패: DB에 접속하거나 조회하지 못했습니다."
    exit 2
  fi
  if [ "$count" -ne 1 ]; then
    echo "[schema] 누락: ${table}.${column}. 수동 SQL ${rest} 을 백업 뒤 적용해야 합니다."
    status=1
  fi
done

[ "$status" -eq 0 ] && echo "[schema] 통과: 필요한 컬럼이 모두 있습니다."
exit "$status"
