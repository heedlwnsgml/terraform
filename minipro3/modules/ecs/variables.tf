variable "name" { type = string }
variable "network" {
  type = object({
    vpc     = string
    subnets = list(string)
    alb     = string
    web     = string
  })
}
variable "storage" {
  type = object({
    repo       = string
    url        = string
    arn        = string
    bucket     = string
    bucket_arn = string
  })
}

variable "digest" {
  type = string
  validation {
    condition     = can(regex("^sha256:[0-9a-f]{64}$", var.digest))
    error_message = "Approved digest required."
  }
}
