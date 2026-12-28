#2
variable "users" {
  type    = list(string)
  default = ["red", "blue", "green"]
}

#3
variable "names" {
  default = ["neo", "trinity", "morpheus"]
}

variable "hero_thousand_faces" {
  description = "map"
  type        = map(string)
  default = {
    neo      = "hero"
    trinity  = "love interest"
    morpheus = "mentor"
  }
}
