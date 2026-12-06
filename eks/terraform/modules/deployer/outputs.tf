output "instance_id" {
  value = aws_instance.deployer.id
}

# Waits until the IP is attached and SSH/egress are open, so SSH provisioners
# that use it (jenkins, app-deploy modules) can connect straight away
output "public_ip" {
  description = "Elastic IP attached to the EC2"
  value       = data.aws_eip.deployer.public_ip
  depends_on = [
    aws_eip_association.deployer,
    aws_vpc_security_group_ingress_rule.admin,
    aws_vpc_security_group_egress_rule.all,
  ]
}

output "private_key" {
  value     = tls_private_key.deployer.private_key_openssh
  sensitive = true
}

output "key_file" {
  value = abspath(local_sensitive_file.deployer_key.filename)
}

output "security_group_id" {
  value = aws_security_group.deployer.id
}
