output "url" {
  value = local.url
}

output "admin_password" {
  value     = random_password.admin.result
  sensitive = true
}

output "job_url" {
  value = "${local.url}job/${var.job_name}/"
}

output "github_webhook_url" {
  value = "${local.url}github-webhook/"
}

output "sonarqube_url" {
  value = "http://${var.host}:9000/"
}
