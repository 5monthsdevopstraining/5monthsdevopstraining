output "cluster_name" {
  value = aws_eks_cluster.this.name
}

output "cluster_arn" {
  value = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  value = aws_eks_cluster.this.endpoint
}

output "cluster_security_group_id" {
  description = "Security group EKS creates for the control plane, the managed nodes and the pods"
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}
