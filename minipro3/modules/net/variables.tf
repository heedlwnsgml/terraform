variable "name" { type = string }
variable "client_cidrs" {
  type = set(string)
}