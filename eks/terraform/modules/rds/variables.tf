variable "name_prefix" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Subnets for the DB subnet group (at least 2 AZs)"
  type        = list(string)
}

variable "allowed_security_group_id" {
  description = "Security group allowed to connect on 5432 (the EKS cluster security group)"
  type        = string
}

variable "engine_version" {
  type = string
}

variable "instance_class" {
  type = string
}

variable "db_name" {
  type    = string
  default = "appdb"
}

variable "username" {
  type    = string
  default = "appadmin"
}
