variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "region_code" {
  description = "Short region code used in resource names"
  type        = string
  default     = "aps1"
}

variable "project" {
  description = "Project name used in resource names"
  type        = string
  default     = "vpcjenkins"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the two public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidr" {
  description = "CIDR block for the private subnet"
  type        = string
  default     = "10.0.3.0/24"
}

variable "my_ip" {
  description = "Your public IP in CIDR form (x.x.x.x/32) - allowed for SSH"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type (Free plan eligible)"
  type        = string
  default     = "t3.micro"
}

variable "public_key_path" {
  description = "Path to the SSH public key"
  type        = string
  default     = "~/.ssh/vpc-jenkins-key.pub"
}

variable "jenkins_instance_type" {
  description = "Instance type for Jenkins (needs more memory for builds)"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "Ubuntu 24.04 AMI ID for the region (from AWS SSM public parameter)"
  type        = string
}