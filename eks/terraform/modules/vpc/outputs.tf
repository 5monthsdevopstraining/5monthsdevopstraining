output "vpc_id" {
  value = aws_vpc.this.id
}

# The subnet outputs wait for their route tables, so whatever is placed in them
# (EKS, nodes, the deployer EC2) already has a working route to the internet.
output "public_subnet_ids" {
  value      = aws_subnet.public[*].id
  depends_on = [aws_route_table_association.public]
}

output "private_subnet_ids" {
  value      = aws_subnet.private[*].id
  depends_on = [aws_route_table_association.private]
}

output "database_subnet_ids" {
  description = "Private subnets + the extra database subnet, for the RDS subnet group"
  value       = concat(aws_subnet.private[*].id, [aws_subnet.database.id])
  depends_on  = [aws_route_table_association.private, aws_route_table_association.database]
}
