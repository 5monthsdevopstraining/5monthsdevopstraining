output "image_tag" {
  description = "Tag of the image deployed by the last terraform apply (Jenkins builds use <build>-<commit>)"
  value       = local.image_tag
}
