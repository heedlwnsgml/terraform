#1-2
# output "user" {
#   value = aws_iam_user.existing_user
# }

#3 for expression - list input
output "upper_names" {
  value = [for name in var.names : upper(name) if length(name) < 5]
}


# 3 for expression - map input
output "bios" {
  value = [for name, role in var.hero_thousand_faces : "${name} is the ${role}"]
}

# output "upper_roles" {
#   value = {for name, role in var.hero_thousand_faces : upper(name) => upper(role)}
# }  