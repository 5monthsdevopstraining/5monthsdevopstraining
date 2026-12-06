variable "name_prefix" {
  description = "Prefix for resource names (<project>-<environment>-<region>)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR of the VPC (split into /20 subnets)"
  type        = string
}

variable "azs" {
  description = "AZs for the public and private subnets (one of each per AZ)"
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2
    error_message = "EKS needs subnets in at least 2 AZs."
  }
}

variable "database_az" {
  description = "AZ of the extra subnet that is only used by the RDS subnet group"
  type        = string
}
