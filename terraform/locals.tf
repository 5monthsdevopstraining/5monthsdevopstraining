locals {
  # e.g. dev-vpcjenkins-aps1 -> vpc-dev-vpcjenkins-aps1-01
  name_suffix = "${var.environment}-${var.project}-${var.region_code}"
}