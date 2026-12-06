# Root module for the private EKS cluster. Creates everything it needs (VPC, EKS, ECR, S3, RDS,
# deployer EC2 with Jenkins + SonarQube + Trivy) and deploys the app over SSH, by calling the
# modules in ./modules (wired together in main.tf). Nothing from ../../terraform is used.
# Runs from your laptop (aws_profile = "" uses the default AWS credentials instead of a profile).

terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    tls = { # SSH key pair for the deployer EC2
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = { # writes the private key to deployer-key.pem
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
    http = { # looks up your public IP and GitHub's webhook IPs
      source  = "hashicorp/http"
      version = "~> 3.4"
    }
    random = { # Jenkins admin password
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile == "" ? null : var.aws_profile # "" = default credentials
  default_tags {
    tags = local.common_tags
  }
}
