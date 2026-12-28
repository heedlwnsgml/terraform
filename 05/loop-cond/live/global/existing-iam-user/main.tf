provider "aws" {
  region = "us-east-2"
}

resource "aws_iam_user" "existing_user" {
  # 1
  # count = length(var.users)
  # name = "neo${var.users[count.index]}"

  # 2
  for_each = toset(var.users)
  name     = each.value

}


