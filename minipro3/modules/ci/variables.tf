variable "name" { type = string }
variable "storage" {
  type = object({
    repo       = string
    url        = string
    arn        = string
    bucket     = string
    bucket_arn = string
  })
}
