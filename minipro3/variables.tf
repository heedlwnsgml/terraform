variable "repository" {
  type = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$", var.repository))
    error_message = "GitHub owner/repository 형식으로 입력하세요."
  }
}
variable "branch" {
  type    = string
  default = "main"
}
variable "connection_arn" {
  description = "배포 리전에서 GitHub 앱 인증을 완료한 CodeConnections ARN"
  type        = string
  validation {
    condition = can(regex(
      "^arn:aws:(codestar-connections|codeconnections):${var.region}:[0-9]{12}:connection/.+$",
      var.connection_arn
    ))
    error_message = "배포 리전의 GitHub 연결 ARN을 지정하세요."
  }
}
# ALB 접근 허용 공인 IP 목록
variable "client_cidrs" {
  type        = set(string)
  description = "실습 PC의 공인 IPv4/32 목록"

  validation {
    condition = length(var.client_cidrs) > 0 && alltrue([
      for cidr in var.client_cidrs :
      can(cidrnetmask(cidr)) && endswith(cidr, "/32")
    ])

    error_message = "IPv4/32 형식의 주소만 허용합니다."
  }
}
variable "deploy" {
  type        = bool
  default     = false
  description = "첫 CI 성공 확인 후 true로 설정"
}
variable "name" {
  type    = string
  default = "minipro3"
  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,17}$", var.name))
    error_message = "영소문자로 시작하는 3~18자 영소문자와 숫자"
  }
}
