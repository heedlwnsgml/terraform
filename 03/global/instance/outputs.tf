output "mybucket_arn" {
  value = data.terraform_remote_state.remoteTFstate.outputs.s3_bucket_arn
}

output "mybucket_id" {
  value = data.terraform_remote_state.remoteTFstate.outputs.s3_bucket_id
}