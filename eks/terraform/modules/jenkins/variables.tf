variable "host" {
  description = "Public IP of the deployer EC2 (SSH target and Jenkins URL)"
  type        = string
}

variable "private_key" {
  description = "SSH private key for ec2-user"
  type        = string
  sensitive   = true
}

variable "instance_id" {
  description = "A new EC2 gets configured again"
  type        = string
}

variable "deploy_env" {
  description = "Contents of /etc/eks-deploy.env (read by eks/scripts/deploy-app.sh)"
  type        = string
}

variable "job_name" {
  type    = string
  default = "eks-sample-app"
}

variable "repo_url" {
  description = "HTTPS clone URL Jenkins builds (a public repo needs no credentials)"
  type        = string
}

variable "branch" {
  description = "Branch whose pushes are deployed"
  type        = string
}

variable "sonar_token" {
  description = "SonarQube analysis token. \"\" on the first apply (the server doesn't exist yet)"
  type        = string
  sensitive   = true
  default     = ""
}
