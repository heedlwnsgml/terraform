variable "digest" {
  default = ""
}
variable "region" {
  default = "us-east-2"
}
variable "monitor" {
  default = false
}
variable "scale" {
  default = false
}
variable "email" {
  type    = string
  default = ""
}
output "region" { value = var.region }
output "artifacts" { value = module.storage.info.bucket }
