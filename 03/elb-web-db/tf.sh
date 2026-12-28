#!/bin/bash

##################################################
# Terraform 통합 관리 스크립트
##################################################
# tf1 : terraform init
# tf2 : terraform plan
# tf3 : terraform apply
# tf4 : terraform destroy
# tf5 : terraform output
# tf6 : terraform state list
# tf7 : terraform fmt
# tf8 : terraform validate
##################################################

set -e

# 프로젝트 경로 설정
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

S3_DIR="$ROOT_DIR/global/s3"
DB_DIR="$ROOT_DIR/stage/data-stores/mysql"
WEB_DIR="$ROOT_DIR/stage/services/webserver-cluster"

# 출력 색상 설정
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m'


##################################################
# Terraform 실행 함수
##################################################

run_tf() {
    local name="$1"
    local dir="$2"
    shift 2

    echo
    echo "=================================================="
    echo -e "${BLUE}[ $name ] terraform $*${NC}"
    echo "=================================================="

    if terraform -chdir="$dir" "$@"; then
        echo -e "${GREEN}[ OK ] $name $* 성공${NC}"
    else
        echo -e "${RED}[ FAIL ] $name $* 실패${NC}"
        exit 1
    fi
}


##################################################
# 메뉴 출력
##################################################

echo "=================================================="
echo "         Terraform Management Script"
echo "=================================================="
echo "  1. Terraform Init"
echo "  2. Terraform Plan"
echo "  3. Terraform Apply"
echo "  4. Terraform Destroy"
echo "  5. Terraform Output"
echo "  6. Terraform State List"
echo "  7. Terraform Format"
echo "  8. Terraform Validate"
echo "  0. Exit"
echo "=================================================="

# 실행 인자가 없으면 직접 입력
if [ $# -eq 0 ]; then
    read -rp "실행할 번호 입력: " SELECT
else
    SELECT="$1"
fi


##################################################
# Terraform 작업 실행
##################################################

case "$SELECT" in

    # 1. Terraform 초기화
    1|tf1|init)
        run_tf "S3" "$S3_DIR" init
        run_tf "MySQL" "$DB_DIR" init
        run_tf "WEB" "$WEB_DIR" init
        ;;


    # 2. Terraform 생성 계획 확인
    2|tf2|plan)
        run_tf "S3" "$S3_DIR" plan
        run_tf "MySQL" "$DB_DIR" plan
        run_tf "WEB" "$WEB_DIR" plan
        ;;


    # 3. Terraform 리소스 생성
    # 생성 순서: S3 -> MySQL -> WEB
    3|tf3|apply)
        run_tf "S3" "$S3_DIR" apply -auto-approve
        run_tf "MySQL" "$DB_DIR" apply -auto-approve
        run_tf "WEB" "$WEB_DIR" apply -auto-approve
        ;;


    # 4. Terraform 리소스 삭제
    # 삭제 순서: WEB -> MySQL
    # State 저장용 S3 버킷은 삭제 제외
    4|tf4|destroy)
        echo -e "${RED}[ WARNING ] WEB 및 MySQL을 삭제합니다.${NC}"
        echo -e "${YELLOW}S3 버킷은 유지됩니다.${NC}"

        read -rp "정말 삭제하시겠습니까? (yes/no): " ANSWER

        if [ "$ANSWER" = "yes" ]; then
            run_tf "WEB" "$WEB_DIR" destroy -auto-approve
            run_tf "MySQL" "$DB_DIR" destroy -auto-approve
        else
            echo "삭제를 취소했습니다."
            exit 0
        fi
        ;;


    # 5. Terraform 출력값 확인
    5|tf5|output)
        run_tf "S3" "$S3_DIR" output
        run_tf "MySQL" "$DB_DIR" output
        run_tf "WEB" "$WEB_DIR" output
        ;;


    # 6. Terraform State 목록 확인
    6|tf6|state)
        run_tf "S3" "$S3_DIR" state list
        run_tf "MySQL" "$DB_DIR" state list
        run_tf "WEB" "$WEB_DIR" state list
        ;;


    # 7. Terraform 코드 정렬
    7|tf7|fmt)
        run_tf "ALL" "$ROOT_DIR" fmt -recursive
        ;;


    # 8. Terraform 코드 유효성 검사
    8|tf8|validate)
        run_tf "S3" "$S3_DIR" validate
        run_tf "MySQL" "$DB_DIR" validate
        run_tf "WEB" "$WEB_DIR" validate
        ;;


    # 종료
    0|exit)
        echo "프로그램을 종료합니다."
        exit 0
        ;;


    # 잘못된 입력
    *)
        echo -e "${RED}[ FAIL ] 잘못된 입력입니다.${NC}"
        exit 1
        ;;

esac

echo
echo "=================================================="
echo -e "${GREEN}[ OK ] 전체 작업 완료${NC}"
echo "=================================================="
