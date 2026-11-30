#!/usr/bin/env bash
# GitHub Actions가 SSM Run Command로 EC2에 보낼 배포 명령 문자열을 만든다 (표준 출력에만 명령을 쓴다).
#
# 사용법: ssm-deploy-command.sh <EC2 bin 디렉터리> <git-sha> <jar-sha256> <저장소의 deploy/scripts 디렉터리>
#
# 생성된 명령은 다음 순서로 확인한 뒤에만 deploy.sh를 실행한다 (SSM은 /bin/sh로 실행하므로 POSIX 문법만 쓴다).
#   1. check-schema.sh 가 있고 실행할 수 있다.
#   2. 설치된 deploy.sh 의 SHA-256이 이 커밋의 deploy/scripts/deploy.sh 와 같다 (구버전이면 차단).
#   3. 설치된 check-schema.sh 의 SHA-256이 이 커밋의 deploy/scripts/check-schema.sh 와 같다.
# 어느 하나라도 다르면 deploy.sh를 실행하지 않고 1로 끝낸다. 기대 해시는 표준 오류에 출력한다 (비밀 아님).
set -uo pipefail

BIN="${1:-}"; SHA="${2:-}"; JAR_SHA="${3:-}"; SCRIPTS="${4:-}"

[[ "$BIN" =~ ^/[A-Za-z0-9_./-]+$ ]] || { echo "bin 디렉터리 경로가 올바르지 않습니다." >&2; exit 1; }
[[ "$SHA" =~ ^[0-9a-f]{40}$ ]] || { echo "git sha 형식이 아닙니다." >&2; exit 1; }
[[ "$JAR_SHA" =~ ^[0-9a-f]{64}$ ]] || { echo "jar sha256 형식이 아닙니다." >&2; exit 1; }
[ -f "$SCRIPTS/deploy.sh" ] && [ -f "$SCRIPTS/check-schema.sh" ] || { echo "저장소 스크립트를 찾지 못했습니다: $SCRIPTS" >&2; exit 1; }

DEPLOY_HASH="$(sha256sum "$SCRIPTS/deploy.sh" | cut -d' ' -f1)"
CHECK_HASH="$(sha256sum "$SCRIPTS/check-schema.sh" | cut -d' ' -f1)"
echo "기대 해시 deploy.sh=${DEPLOY_HASH} check-schema.sh=${CHECK_HASH}" >&2

CMD="[ -x '$BIN/check-schema.sh' ] || { echo '[gate] check-schema.sh 가 없거나 실행할 수 없습니다. 배포하지 않습니다.'; exit 1; }; \
printf '%s  %s\n' '$DEPLOY_HASH' '$BIN/deploy.sh' | sha256sum -c --status - \
  && printf '%s  %s\n' '$CHECK_HASH' '$BIN/check-schema.sh' | sha256sum -c --status - \
  || { echo '[gate] 설치된 deploy.sh 또는 check-schema.sh 가 이 커밋의 버전과 다릅니다. 구버전으로 보고 배포하지 않습니다. docs/DEPLOYMENT.md 7.0.1절.'; exit 1; }; \
'$BIN/deploy.sh' '$SHA' '$JAR_SHA'"
printf '%s\n' "$CMD"
