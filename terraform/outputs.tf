output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_id" {
  value = aws_subnet.private.id
}

output "jenkins_public_ip" {
  value = aws_eip.jenkins.public_ip
}

output "jenkins_url" {
  value = "http://${aws_eip.jenkins.public_ip}:8080"
}

output "public_app_ip" {
  value = aws_eip.public_app.public_ip
}

output "public_app_private_ip" {
  value = aws_instance.public_app.private_ip
}

output "private_app_private_ip" {
  value = aws_instance.private_app.private_ip
}

output "public_app_url" {
  value = "http://${aws_eip.public_app.public_ip}/"
}

output "private_app_url_via_proxy" {
  value = "http://${aws_eip.public_app.public_ip}:8080/"
}

output "ssh_jenkins" {
  value = "ssh -i ~/.ssh/vpc-jenkins-key ubuntu@${aws_eip.jenkins.public_ip}"
}

output "ssh_public_app" {
  value = "ssh -i ~/.ssh/vpc-jenkins-key ubuntu@${aws_eip.public_app.public_ip}"
}