output "EC2_public_Ip" {
  value = aws_instance.myDEVEC2.public_ip
}

output "EC2_uri" {
  value = "curl http://${aws_instance.myDEVEC2.public_ip}"
}

output "EC2_ssh_uri" {
  value = "ssh -i ~/.ssh/id_ed25519 ec2-user@${aws_instance.myDEVEC2.public_ip}"
}