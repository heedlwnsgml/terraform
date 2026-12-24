output "alb_url" {
  value = module.alb.url
}

output "web_asg_name" {
  value = module.web.asg_name
}

output "database_writer_endpoint" {
  value = module.database.connection.host
}

output "database_reader_endpoint" {
  value = module.database.reader_endpoint
}