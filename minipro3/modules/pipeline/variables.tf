variable "name" { type = string }
variable "repo" { type = string }
variable "branch" { type = string }
variable "connection" { type = string }
variable "storage" {
  type = object({
    repo       = string
    url        = string
    arn        = string
    bucket     = string
    bucket_arn = string
  })
}
variable "build_arn" { type = string }
variable "deploy" { type = bool }
variable "service" {
  type = object({
    cluster = string
    service = string
    arn     = string
    role    = string
    url     = string
    tg      = string
  })
}
