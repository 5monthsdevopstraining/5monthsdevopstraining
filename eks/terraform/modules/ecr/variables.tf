variable "name" {
  description = "ECR repository name"
  type        = string
}

variable "keep_images" {
  description = "Older images beyond this count are deleted"
  type        = number
  default     = 10
}
