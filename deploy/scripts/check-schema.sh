#!/usr/bin/env bash
# 배포 전 읽기 전용 스키마 점검. 새 JAR가 쓰는 컬럼이 운영 DB에 있는지만 확인한다. 아무것도 바꾸지 않는다.
# 필요한 값: DB_CHECK_HOST(기본 127.0.0.1), DB_CHECK_NAME, DB_CHECK_USER, 비밀번호는 MYSQL_PWD 환경변수.
# 값과 비밀번호는 출력하지 않는다.
# 종료 코드: 0 통과, 1 누락, 2 DB 접속 또는 조회 실패.
set -uo pipefail

: "${DB_CHECK_NAME:?DB_CHECK_NAME 이 필요합니다}"
: "${DB_CHECK_USER:?DB_CHECK_USER 가 필요합니다}"
DB_HOST="${DB_CHECK_HOST:-127.0.0.1}"

# 형식: 테이블.컬럼 | 이 컬럼을 만드는 수동 SQL. 목록은 신규 JAR가 엔티티에서 읽는 컬럼이다.
REQUIRED=(
  "restaurant.kakao_place_id|009_add_restaurant_kakao_place_id.sql"
)

status=0
for item in "${REQUIRED[@]}"; do
  table="${item%%.*}"
  rest="${item#*|}"
  column="${item#*.}"; column="${column%%|*}"
  sql_file="${rest}"
  count="$(mysql -N -h "$DB_HOST" -u "$DB_CHECK_USER" "$DB_CHECK_NAME" -e \
    "SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = '${table}' AND COLUMN_NAME = '${column}'" \
    2>/dev/null)"
  if [ $? -ne 0 ] || ! [[ "$count" =~ ^[0-9]+$ ]]; then
    echo "[schema] 점검 실패: DB에 접속하거나 조회하지 못했습니다."
    exit 2
  fi
  if [ "$count" -ne 1 ]; then
    echo "[schema] 누락: ${table}.${column}. 수동 SQL ${sql_file} 을 백업 뒤 적용한 다음 다시 배포합니다."
    status=1
  fi
done

[ "$status" -eq 0 ] && echo "[schema] 통과: 필요한 컬럼이 모두 있습니다."
exit "$status"
