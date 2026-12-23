# Copyright (c) HashiCorp, Inc.
# SPDX-License-Identifier: MPL-2.0

# Output declarations
output "vpc_id" {
  value = module.vpc.vpc_id
}

output "lb_dns_name" {
  value = module.elb_http.elb_dns_name
}

output "lb_url" {
  value = "http://${module.elb_http.elb_dns_name}/"
}

output "instances" {
  value = module.ec2_instances.instance_ids
}

output "iinstance_count" {
  value = length(module.ec2_instances.instance_ids)
}