# eks/scripts/*.sh read these with "terraform output -raw <name>"

output "aws_region" {
  value = var.aws_region
}

output "aws_profile" {
  value = var.aws_profile
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Private API endpoint - only reachable from inside the VPC"
  value       = module.eks.cluster_endpoint
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "s3_bucket" {
  value = module.s3.bucket
}

output "s3_upload_prefix" {
  value = local.upload_prefix
}

output "deployer_instance_id" {
  value = module.deployer.instance_id
}

output "deployer_public_ip" {
  description = "SSH target for eks/scripts/ssh.sh and kubectl.sh (Elastic IP)"
  value       = module.deployer.public_ip
}

output "deployer_key_file" {
  value = module.deployer.key_file
}

output "ssh_command" {
  value = "ssh -i ${module.deployer.key_file} ec2-user@${module.deployer.public_ip}"
}

output "image_tag" {
  description = "Tag of the image deployed by the last terraform apply (Jenkins builds use <build>-<commit>)"
  value       = module.app_deploy.image_tag
}

########## Jenkins / SonarQube ##########

output "jenkins_url" {
  value = module.jenkins.url
}

output "jenkins_admin_user" {
  value = "admin"
}

output "jenkins_admin_password" {
  value     = module.jenkins.admin_password
  sensitive = true # terraform output -raw jenkins_admin_password
}

output "jenkins_job_url" {
  value = module.jenkins.job_url
}

output "github_webhook_url" {
  description = "GitHub repo -> Settings -> Webhooks -> Add webhook: this Payload URL, content type application/json, just the push event"
  value       = module.jenkins.github_webhook_url
}

output "sonarqube_url" {
  value = module.jenkins.sonarqube_url
}

########## RDS ##########

output "rds_endpoint" {
  value = module.rds.endpoint
}

output "rds_secret_arn" {
  description = "Secrets Manager secret with the RDS master username/password"
  value       = module.rds.master_user_secret_arn
}
