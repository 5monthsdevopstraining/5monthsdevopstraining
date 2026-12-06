output "address" {
  value = aws_db_instance.app.address
}

output "port" {
  value = aws_db_instance.app.port
}

output "endpoint" {
  value = aws_db_instance.app.endpoint
}

output "db_name" {
  value = aws_db_instance.app.db_name
}

output "master_user_secret_arn" {
  description = "Secrets Manager secret with the master username/password"
  value       = aws_db_instance.app.master_user_secret[0].secret_arn
}
