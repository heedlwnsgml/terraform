#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
home="$HOME/.local/share/minipro3"
export TF_DATA_DIR="$home/tfdata"
vars="$home/inputs.tfvars"
test -s "$vars" || { echo "Missing $vars"; exit 1; }
export AWS_PAGER=""
# 현재 공인 IPv4 자동 조회
cidr_args=()

case "${1:-}" in
  plan|tf2|apply|tf3|deploy)
    CURRENT_IP=$(curl -4fsS --max-time 10 https://checkip.amazonaws.com)

    # IPv4 주소 유효성 검사
    if ! python3 -c 'import ipaddress, sys; ipaddress.IPv4Address(sys.argv[1])' "$CURRENT_IP"; then
      echo "[ FAIL ] 공인 IP 조회 실패"
      exit 1
    fi

    cidr_args=("-var=client_cidr=${CURRENT_IP}/32")

    echo "[ OK ] 현재 공인 IP: ${CURRENT_IP}/32"
    ;;
esac

tf() { terraform "$@"; }
out() { tf output -raw "$1"; }
latest() {
  aws codepipeline list-pipeline-executions --region "$(out region)" \
    --pipeline-name "$(out pipeline)" --max-items 1 \
    --query 'pipelineExecutionSummaries[0].status' --output json | jq -r '. // "None"'
}
# Review a fresh plan and apply only that plan.
change() {
  local p
  p=$(mktemp "$home/plan.XXXXXXXX")
  trap 'rm -f -- "${planfile:-}" "${candidate:-}"' EXIT
  planfile=$p
  tf plan -input=false -var-file="${candidate:-$vars}" "${cidr_args[@]}" -out="$p" "$@"
  read -rp "Apply this plan? (yes/no) " answer
  [[ "$answer" == yes ]] || exit 1
  tf apply "$p"
  if [[ -n "${candidate:-}" ]]; then
    mv -- "$candidate" "$vars"
  fi
}

unset candidate planfile
case "${1:-}" in
  init|tf1)
    tf init -backend-config="path=$home/terraform.tfstate"
    tf fmt -recursive
    tf validate ;;
  plan|tf2)
    tf plan -input=false -var-file="$vars" "${cidr_args[@]}" ;;
  apply|tf3)
    change ;;
  deploy)
    # Pin one execution and its Git revision.
    rev=$(git rev-parse HEAD)
    pipe=$(out pipeline)
    region=$(out region)
    id=$(aws codepipeline list-pipeline-executions --region "$region" \
      --pipeline-name "$pipe" --max-items 1 --output json |
      jq -er '.pipelineExecutionSummaries[0].pipelineExecutionId')
    execution() {
      aws codepipeline get-pipeline-execution --region "$region" \
        --pipeline-name "$pipe" --pipeline-execution-id "$id" --output json
    }
    for n in {1..60}; do
      result=$(execution)
      state=$(jq -er '.pipelineExecution.status' <<< "$result")
      echo "$state"
      case "$state" in
        Succeeded) break ;;
        InProgress|None|Queued) sleep 10 ;;
        *) exit 1 ;;
      esac
    done
    [[ "$state" == Succeeded ]] || exit 1
    actual=$(jq -er '.pipelineExecution.artifactRevisions[0].revisionId' \
      <<< "$result")
    [[ "$actual" == "$rev" ]] || { echo "Wrong Git revision"; exit 1; }
    digest=$(aws codepipeline list-action-executions --region "$region" \
      --pipeline-name "$pipe" --filter "pipelineExecutionId=$id" \
      --output json | jq -er '
        [.actionExecutionDetails[]
         | select(.actionName=="BuildTestPush" and .status=="Succeeded")
         | .output.outputVariables.APPROVED_DIGEST]
        | if length==1 then .[0] else error("Check CI") end')
    [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]]
    candidate=$(mktemp "$home/input.XXXXXXXX")
    trap 'rm -f -- "$candidate"' EXIT
    awk -v d="$digest" '
      /^digest *=/ { n++; print "digest = \"" d "\""; next }
      /^deploy *= *false *$/ { m++; print "deploy = true"; next }
      { print }
      END { if (n!=1 || m!=1) exit 1 }
    ' "$vars" > "$candidate"
    change ;;
  status)
    latest
    tf output -json | jq '{url:.url.value,region:.region.value}' ;;
  performance) python3 tests/check.py perf ;;
  security) python3 tests/check.py security ;;
  destroy|tf4)
    change -destroy ;;
  *)
    echo "init plan apply deploy status performance security destroy"
    exit 2 ;;
esac
