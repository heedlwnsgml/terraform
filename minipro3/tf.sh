#!/usr/bin/env bash

# 오류 발생 시 실행 중단
set -euo pipefail

# 새로 생성하는 파일의 접근 권한 제한
umask 077

# 스크립트가 위치한 프로젝트 디렉터리로 이동
cd "$(dirname "$0")"

# 개인 설정 및 Terraform State 저장 경로
home="$HOME/.local/share/minipro3"

# Terraform 작업 디렉터리 설정
export TF_DATA_DIR="$home/tfdata"

# 개인 변수 파일 설정
vars="$home/inputs.tfvars"

# 개인 변수 파일 존재 여부 확인
test -s "$vars" || {
  echo "Missing $vars"
  exit 1
}

# AWS CLI 페이지 출력 비활성화
export AWS_PAGER=""

# Terraform 명령어 실행 함수
tf() {
  terraform "$@"
}

# Terraform Output 조회 함수
out() {
  tf output -raw "$1"
}

# CodePipeline 최근 실행 상태 조회
latest() {
  aws codepipeline list-pipeline-executions \
    --region "$(out region)" \
    --pipeline-name "$(out pipeline)" \
    --max-items 1 \
    --query 'pipelineExecutionSummaries[0].status' \
    --output json |
    jq -r '. // "None"'
}

# Terraform Plan 생성 및 사용자 승인 후 적용
change() {
  local p

  # 임시 Plan 파일 생성
  p=$(mktemp "$home/plan.XXXXXXXX")

  # 종료 시 임시 파일 정리
  trap 'rm -f -- "${planfile:-}" "${candidate:-}"' EXIT

  planfile=$p

  # Terraform 실행 계획 생성
  tf plan \
    -input=false \
    -var-file="${candidate:-$vars}" \
    -out="$p" \
    "$@"

  # 사용자 승인
  read -rp "Apply this plan? (yes/no) " answer

  [[ "$answer" == yes ]] || exit 1

  # 승인한 Plan 적용
  tf apply "$p"

  # 배포 성공 시 개인 변수 파일 갱신
  if [[ -n "${candidate:-}" ]]; then
    mv -- "$candidate" "$vars"
  fi
}

# 임시 변수 초기화
unset candidate planfile

# 명령어 분기
case "${1:-}" in

  # Terraform 초기화
  init|tf1)
    tf init -backend-config="path=$home/terraform.tfstate"
    tf fmt -recursive
    tf validate
    ;;

  # Terraform 실행 계획 확인
  plan|tf2)
    tf plan -input=false -var-file="$vars"
    ;;

  # Terraform 리소스 생성 및 변경
  apply|tf3)
    change
    ;;

  # 최초 ECS 배포 및 CD 구성
  deploy)

    # 현재 Git Commit ID 조회
    rev=$(git rev-parse HEAD)

    # Terraform Output 조회
    pipe=$(out pipeline)
    region=$(out region)

    # 최근 CodePipeline 실행 ID 조회
    id=$(aws codepipeline list-pipeline-executions \
      --region "$region" \
      --pipeline-name "$pipe" \
      --max-items 1 \
      --output json |
      jq -er '.pipelineExecutionSummaries[0].pipelineExecutionId')

    # 특정 파이프라인 실행 정보 조회
    execution() {
      aws codepipeline get-pipeline-execution \
        --region "$region" \
        --pipeline-name "$pipe" \
        --pipeline-execution-id "$id" \
        --output json
    }

    # CI 완료 대기
    # 최대 60회, 10초 간격
    for n in {1..60}; do

      result=$(execution)

      state=$(jq -er '.pipelineExecution.status' <<< "$result")

      echo "$state"

      case "$state" in
        Succeeded)
          break
          ;;
        InProgress|None|Queued)
          sleep 10
          ;;
        *)
          exit 1
          ;;
      esac

    done

    # CI 성공 여부 확인
    [[ "$state" == Succeeded ]] || exit 1

    # CodePipeline에서 사용한 Git Commit ID 조회
    actual=$(jq -er \
      '.pipelineExecution.artifactRevisions[0].revisionId' \
      <<< "$result")

    # 현재 Git Commit과 빌드된 Commit 일치 여부 확인
    [[ "$actual" == "$rev" ]] || {
      echo "Wrong Git revision"
      exit 1
    }

    # CodeBuild에서 승인된 이미지 Digest 조회
    digest=$(aws codepipeline list-action-executions \
      --region "$region" \
      --pipeline-name "$pipe" \
      --filter "pipelineExecutionId=$id" \
      --output json |
      jq -er '
        [.actionExecutionDetails[]
         | select(.actionName=="BuildTestPush" and .status=="Succeeded")
         | .output.outputVariables.APPROVED_DIGEST]
        | if length==1 then .[0] else error("Check CI") end')

    # SHA256 Digest 형식 확인
    [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]]

    # 배포용 임시 변수 파일 생성
    candidate=$(mktemp "$home/input.XXXXXXXX")

    # 오류 발생 시 임시 파일 정리
    trap 'rm -f -- "$candidate"' EXIT

    # 승인된 이미지 Digest 적용
    # deploy = false를 true로 변경
    awk -v d="$digest" '
      /^digest *=/ {
        n++
        print "digest = \"" d "\""
        next
      }

      /^deploy *= *false *$/ {
        m++
        print "deploy = true"
        next
      }

      {
        print
      }

      END {
        if (n!=1 || m!=1) exit 1
      }
    ' "$vars" > "$candidate"

    # Terraform 실행 계획 생성 및 적용
    change
    ;;

  # 파이프라인 상태 및 ALB URL 조회
  status)
    latest

    tf output -json |
      jq '{url:.url.value,region:.region.value}'
    ;;

  # 성능 테스트
  performance)
    python3 tests/check.py perf
    ;;

  # 보안 테스트
  security)
    python3 tests/check.py security
    ;;

  # Terraform 리소스 삭제
  destroy|tf4)
    change -destroy
    ;;

  # 잘못된 명령어 입력 시 사용법 출력
  *)
    echo "========================================"
    echo "     Mini Project 3 Terraform Script"
    echo "========================================"
    echo "./tf.sh init        | tf1"
    echo "./tf.sh plan        | tf2"
    echo "./tf.sh apply       | tf3"
    echo "./tf.sh destroy     | tf4"
    echo "./tf.sh deploy"
    echo "./tf.sh status"
    echo "./tf.sh performance"
    echo "./tf.sh security"
    echo "========================================"
    exit 2
    ;;

esac