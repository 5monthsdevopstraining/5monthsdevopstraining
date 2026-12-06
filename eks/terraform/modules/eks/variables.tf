variable "cluster_name" {
  type = string
}

variable "kubernetes_version" {
  type = string
}

variable "subnet_ids" {
  description = "Private subnets for the API endpoint ENIs and the worker nodes"
  type        = list(string)
}

variable "node_instance_type" {
  type = string
}

variable "node_desired_size" {
  type = number
}

variable "node_min_size" {
  type = number
}

variable "node_max_size" {
  type = number
}

########## Pod Identity ##########

variable "app_namespace" {
  description = "Namespace of the app (must match eks/k8s/*.yaml)"
  type        = string
}

variable "app_service_account" {
  description = "Service account of the app pods (must match eks/k8s/01-serviceaccount.yaml)"
  type        = string
}

variable "app_s3_bucket_arn" {
  description = "Bucket the app pods upload to"
  type        = string
}

variable "app_s3_prefix" {
  description = "Folder in the bucket the app pods may write to"
  type        = string
}

variable "lbc_namespace" {
  type = string
}

variable "lbc_service_account" {
  description = "Must match LBC_SA in eks/scripts/deploy-app.sh"
  type        = string
}

variable "console_admin_arns" {
  description = "Extra IAM user/role ARNs that get cluster-admin"
  type        = list(string)
  default     = []
}
