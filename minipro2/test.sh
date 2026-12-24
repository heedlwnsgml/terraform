#!/usr/bin/env bash
set -uo pipefail

cd -- "$(dirname -- "$0")" || exit 1

passed=0
failed=0
region="us-east-2"
attempts=30
interval=10

# 점검 결과 출력
check() {
    local label=$1
    shift
    if "$@"; then
        printf '[ OK ] %s 성공\n' "$label"
        passed=$((passed + 1))
    else
        printf '[ FAIL ] %s 실패\n' "$label"
        failed=$((failed + 1))
    fi
}

aws_read() {
    aws --no-cli-pager --region "$region" "$@"
}

# ALB 대상 등록 및 상태 확인이 끝날 때까지 재시도
retry() {
    local attempt
    for ((attempt = 1; attempt <= attempts; attempt++)); do
        if "$@"; then
            return 0
        fi
        if ((attempt < attempts)); then
            sleep "$interval"
        fi
    done
    return 1
}

check_tools() {
    command -v terraform >/dev/null &&
        command -v aws >/dev/null &&
        command -v curl >/dev/null
}

check_aws_auth() {
    aws_read sts get-caller-identity >/dev/null
}

read_outputs() {
    alb_url=$(terraform output -raw alb_url) &&
        asg_name=$(terraform output -raw web_asg_name) &&
        db_endpoint=$(terraform output -raw database_writer_endpoint) &&
        [[ "$alb_url" == http://* && -n "$asg_name" && -n "$db_endpoint" ]]
}

read_alb() {
    local alb_data
    alb_data=$(aws_read elbv2 describe-load-balancers \
        --query "LoadBalancers[?DNSName=='${alb_url#http://}'] | [0].[LoadBalancerArn,VpcId,State.Code,Scheme,length(AvailabilityZones)]" \
        --output text) || return 1
    read -r alb_arn vpc_id alb_state alb_scheme alb_zones <<< "$alb_data"
    [[ "$vpc_id" == vpc-* ]]
}

check_network() {
    local pub_count pri_count
    pub_count=$(aws_read ec2 describe-subnets \
        --filters "Name=vpc-id,Values=$vpc_id" 'Name=tag:Name,Values=myPubSN1,myPubSN2' \
        --query 'length(Subnets)' --output text) || return 1
    pri_count=$(aws_read ec2 describe-subnets \
        --filters "Name=vpc-id,Values=$vpc_id" 'Name=tag:Name,Values=myPriSN1,myPriSN2' \
        --query 'length(Subnets)' --output text) || return 1
    [[ "$pub_count" == 2 && "$pri_count" == 2 ]]
}

check_alb() {
    read_alb && [[ "$alb_state" == active && "$alb_scheme" == internet-facing && "$alb_zones" == 2 ]]
}

check_asg() {
    local zones first second extra
    zones=$(aws_read autoscaling describe-auto-scaling-groups \
        --auto-scaling-group-names "$asg_name" \
        --query 'AutoScalingGroups[0].Instances[?LifecycleState==`InService` && HealthStatus==`Healthy`].AvailabilityZone' \
        --output text) || return 1
    read -r first second extra <<< "$zones"
    [[ -n "$first" && -n "$second" && -z "$extra" && "$first" != "$second" ]]
}

check_target_group() {
    local target_group stats healthy total
    target_group=$(aws_read elbv2 describe-listeners \
        --load-balancer-arn "$alb_arn" \
        --query 'Listeners[?Port==`80`] | [0].DefaultActions[?Type==`forward`] | [0].TargetGroupArn' \
        --output text) || return 1
    [[ "$target_group" == arn:* ]] || return 1

    stats=$(aws_read elbv2 describe-target-health --target-group-arn "$target_group" \
        --query '[length(TargetHealthDescriptions[?TargetHealth.State==`healthy`]),length(TargetHealthDescriptions)]' \
        --output text) || return 1
    read -r healthy total <<< "$stats"
    [[ "$healthy" == 2 && "$total" == 2 ]]
}

check_database() {
    local cluster cluster_id status count writers zones first second extra
    cluster=$(aws_read rds describe-db-clusters \
        --query "DBClusters[?Endpoint=='$db_endpoint'] | [0].[DBClusterIdentifier,Status,length(DBClusterMembers),length(DBClusterMembers[?IsClusterWriter])]" \
        --output text) || return 1
    read -r cluster_id status count writers <<< "$cluster"
    [[ "$status" == available && "$count" == 2 && "$writers" == 1 ]] || return 1
    zones=$(aws_read rds describe-db-instances \
        --query "DBInstances[?DBClusterIdentifier=='$cluster_id' && DBInstanceStatus=='available'].AvailabilityZone" \
        --output text) || return 1
    read -r first second extra <<< "$zones"
    [[ -n "$first" && -n "$second" && -z "$extra" && "$first" != "$second" ]]
}

check_http() {
    local response
    response=$(curl -fsS --connect-timeout 5 --max-time 15 "$alb_url/healthz") &&
        [[ "$response" == OK ]]
}

check_php_database() {
    local response
    response=$(curl -fsS --connect-timeout 5 --max-time 25 "$alb_url/") &&
        [[ "$response" == *"Aurora MySQL TLS connection OK"* ]]
}

printf '%s\n' 'Mini Project 2 배포 점검'

check '필수 명령(terraform, aws, curl) 확인' check_tools
((failed == 0)) || exit 1
check 'AWS 인증 확인' check_aws_auth
((failed == 0)) || exit 1

check 'Terraform 출력 읽기' read_outputs
((failed == 0)) || exit 1

check 'ALB 활성 상태 및 2개 AZ 확인' retry check_alb
if [[ "${vpc_id:-}" == vpc-* ]]; then
    check 'VPC의 퍼블릭 2개·프라이빗 2개 서브넷 확인' check_network
else
    printf '[ FAIL ] VPC의 퍼블릭 2개·프라이빗 2개 서브넷 확인 실패\n'
    failed=$((failed + 1))
fi
check 'ASG에서 서로 다른 AZ에 정상 EC2 2대 확인' retry check_asg
if [[ "${alb_arn:-}" == arn:* ]]; then
    check '대상 그룹에서 Healthy 2대 확인' retry check_target_group
else
    printf '[ FAIL ] 대상 그룹에서 Healthy 2대 확인 실패\n'
    failed=$((failed + 1))
fi
check 'Aurora 클러스터 Writer 1대·Reader 1대 구성 확인' check_database
check 'ALB를 통한 Apache /healthz 응답 확인' check_http
check 'PHP에서 Aurora MySQL TLS 접속 및 SELECT 1 확인' check_php_database

printf '\n점검 결과 | 성공 %d개 | 실패 %d개\n' "$passed" "$failed"
((failed == 0))

