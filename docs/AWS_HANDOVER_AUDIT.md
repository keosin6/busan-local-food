# AWS 서버 인수인계 대조 메모 (Stage 11)

> 상태: 조사 메모. 실제 서버와 AWS 자원은 확인하지 않았다. 인수인계 열은 사용자가 전달한 내용이며 검증되지 않았다.
> 이 문서는 코드, 워크플로, AWS 자원을 바꾸지 않는다.
> 계정 ID, 역할 ARN, 버킷 이름, 인스턴스 ID는 저장소에 넣지 않고 자리표시자(`<...>`)로 적는다. 실제 값은 운영자가 GitHub Variables와 서버 설정에서 확인한다.

## 1. main 배포 설계 (기준)

| 항목 | main 설계 | 출처 |
|---|---|---|
| 워크플로 | `.github/workflows/deploy.yml`, 동시성 그룹 `production-deploy` | main |
| 아티팩트 | `s3://${DEPLOY_ARTIFACT_BUCKET}/releases/${GITHUB_SHA}.jar` | deploy.yml, DEPLOYMENT 9.3절 |
| 검증 | CI에서 SHA-256 계산, `deploy.sh`가 서버에서 다시 검사 | deploy.sh |
| 호출 | SSM `AWS-RunShellScript`로 `/opt/busan-local-food/bin/deploy.sh <SHA> <sha256>` | deploy.yml |
| 서비스 | systemd `busan-local-food`, `EnvironmentFile=/etc/busan-local-food/app.env` | deploy/systemd |
| 헬스 체크 | `GET http://127.0.0.1:8080/` 가 200 | deploy.sh |
| 롤백 | 실패 시 직전 JAR로 자동 복구 (종료 코드 2·3·4) | deploy.sh |
| Repository Variables | `AWS_REGION`, `AWS_DEPLOY_ROLE_ARN`, `DEPLOY_ARTIFACT_BUCKET`, `EC2_INSTANCE_ID` | deploy.yml |

## 2. 서버 대조 (인수인계 기준)

| 항목 | main | 인수인계 | 판정 |
|---|---|---|---|
| 배포 스크립트 | `/opt/busan-local-food/bin/deploy.sh` (SHA 검사, 자동 롤백) | `/usr/local/bin/busan-deploy` | 불일치. SHA 검증과 롤백 존재 여부 불명 |
| 서비스명 | `busan-local-food` | `busan-food` | 불일치. 유닛 이름, 환경파일 경로, drop-in 이름 영향 |
| 헬스 경로 | `/` | `/actuator/health` | 불일치. 프로젝트에 actuator 의존성이 없어 실패 가능 |
| 아티팩트 경로 | `releases/<sha>.jar` | `deploy/<sha>.jar` | 불일치 |
| 버킷 | 전용 `DEPLOY_ARTIFACT_BUCKET` (T22 결정) | 앱 버킷 이름 (이미지 버킷으로 보임) | T22와 충돌. 이미지 버킷에 `deploy/` 접두사를 두면 권한 분리가 안 됨 |
| 실행 방식 | `deploy.sh`: SHA 검사, 원자적 링크 교체, 헬스 체크, 롤백 | `busan-deploy <jar> <health_path>`, 내부 구현 미상 | 확인 필요 |

## 3. S3 권한 대조

- GitHub 배포 역할: main은 `releases/*`에 `s3:PutObject`만 필요하다. 인수인계 정책 경로가 `deploy/*`이면 업로드가 실패한다. 정책 내용은 확인하지 않았다.
- EC2 역할: `DEPLOY_ARTIFACT_BUCKET/releases/*`에 `s3:GetObject`가 필요하다. `deploy/*`만 있으면 다운로드가 실패한다.
- 이미지 버킷 권한(`AWS_S3_BUCKET/*`의 Put, Delete)은 배포 권한과 분리해야 한다.

## 4. 첫 배포 전 필요한 변경 (main 설계 유지 기준)

1. 인벤토리: 서버와 IAM에서 읽기 전용 명령으로 현재 상태를 확인한다.
2. 결정 (사용자): 배포 아티팩트 버킷을 새로 만들지, 이미지 버킷의 `releases/`를 쓸지. T22 원칙상 전용 버킷이 맞다.
3. IAM 추가 (기존 정책은 삭제하지 않음): GitHub 역할에 `releases/*` `PutObject`, EC2 역할에 `releases/*` `GetObject`. 검증 후 `deploy/*`를 제거한다.
4. 서버 정렬: `/opt/busan-local-food`에 `deploy.sh`를 설치하고, `/etc/busan-local-food/deploy.env`에 `DEPLOY_ARTIFACT_BUCKET`을 둔다. 서비스명을 `busan-local-food`로 맞출 때는 실행 중인 서비스를 멈추는 순서를 따로 정한다.
5. 헬스 경로: `/actuator/health`를 `/`로 맞춘다.
6. GitHub Variables 4개를 저장소 Variables에 입력한다. Secrets에는 넣지 않는다.
7. 드라이런: 배포 없이 역할 가정, 업로드·다운로드 권한, `deploy.sh` 설치 여부를 확인한다.
8. 첫 배포: 위가 모두 통과한 뒤 `workflow_dispatch`로 한 번 실행한다.

## 5. Repository Variables

| 이름 | 값 | 비고 |
|---|---|---|
| `AWS_REGION` | 인수인계값 (리전) | 운영자가 Variables에 입력 |
| `AWS_DEPLOY_ROLE_ARN` | `<배포 역할 ARN>` | 신뢰 정책의 sub가 `main`인지 확인 필요 |
| `DEPLOY_ARTIFACT_BUCKET` | 미정 | T22에 따라 전용 버킷 권장 |
| `EC2_INSTANCE_ID` | `<인스턴스 ID>` | 운영자가 Variables에 입력 |

## 6. 읽기 전용 확인 명령

```bash
# 서버
systemctl list-units --type=service --all | grep -i busan
systemctl cat busan-food 2>/dev/null
systemctl status busan-food --no-pager
ls -l /usr/local/bin/busan-deploy && file /usr/local/bin/busan-deploy
ls -la /etc/busan-food /etc/busan-local-food /opt/busan-food /opt/busan-local-food 2>/dev/null
grep -rn "EnvironmentFile\|ExecStart" /etc/systemd/system/busan* 2>/dev/null
```

```bash
# IAM (읽기 전용)
aws iam get-role --role-name <배포 역할 이름> --query 'Role.AssumeRolePolicyDocument'
aws iam list-role-policies --role-name <배포 역할 이름>
aws iam list-attached-role-policies --role-name <배포 역할 이름>
aws iam get-role-policy --role-name <배포 역할 이름> --policy-name <정책명>
aws ec2 describe-instances --instance-ids <인스턴스 ID> \
  --query 'Reservations[].Instances[].IamInstanceProfile.Arn'
```

## 7. 확정되지 않은 항목

- 서버의 실제 서비스 상태, 배포 스크립트 내용, 환경파일 경로
- GitHub 배포 역할과 EC2 역할의 실제 정책 내용
- 인수인계 버킷이 이미지 버킷인지 여부
- 위 명령의 결과가 와야 2절과 3절 표를 실제 값으로 채울 수 있다.
