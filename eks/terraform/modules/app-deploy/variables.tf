variable "host" {
  description = "Public IP of the deployer EC2"
  type        = string
}

variable "private_key" {
  description = "SSH private key for ec2-user"
  type        = string
  sensitive   = true
}

variable "instance_id" {
  description = "A new deployer EC2 triggers a new deploy"
  type        = string
}

variable "deploy_env" {
  description = "Contents of /etc/eks-deploy.env; a change triggers a new deploy"
  type        = string
}

variable "app_dir" {
  description = "Local path of the app source (folder with the Dockerfile)"
  type        = string
}

variable "k8s_dir" {
  description = "Local path of the Kubernetes manifests"
  type        = string
}

variable "deploy_script" {
  description = "Local path of eks/scripts/deploy-app.sh"
  type        = string
}
