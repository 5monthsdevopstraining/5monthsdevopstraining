variable "name_prefix" {
  type = string
}

variable "instance_type" {
  description = "Runs Jenkins + SonarQube + the .NET build: needs at least 4 GB RAM, 8 GB is safer"
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_id" {
  description = "Public subnet for the EC2"
  type        = string
}

variable "admin_cidrs" {
  description = "CIDRs allowed to SSH and open Jenkins/SonarQube. [] = only your current public IP"
  type        = list(string)
  default     = []
}

variable "key_file" {
  description = "Where the generated SSH private key is written on your laptop"
  type        = string
}

variable "eip_name" {
  description = "Name tag of the Elastic IP created by eks/terraform-static"
  type        = string
}

########## What the EC2 is allowed to use ##########

variable "cluster_name" {
  type = string
}

variable "cluster_arn" {
  type = string
}

variable "cluster_security_group_id" {
  description = "EKS cluster security group: the EC2 gets HTTPS access to the private API endpoint"
  type        = string
}

variable "ecr_repository_arn" {
  type = string
}

variable "rds_secret_arn" {
  type = string
}
