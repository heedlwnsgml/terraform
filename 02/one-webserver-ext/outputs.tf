output "public_ip" {
  value       = aws_instance.myinstance.public_ip
  description = "The public IP of the Instance"
}