# How the modules fit together:
#
#   vpc ──► eks ──► rds            (RDS allows 5432 from the EKS cluster security group)
#    │       │       │
#    │       ▼       ▼
#    └────► deployer ◄── ecr, s3   (EC2 + IAM role allowed to push to ECR, use the cluster, read the DB secret)
#              │
#              ▼
#           jenkins                (writes /etc/eks-deploy.env + Jenkins config over SSH)
#              │
#              ▼
#           app_deploy             (first deploy during apply; deletes the Ingress/ALB on destroy)

data "aws_caller_identity" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  name_prefix  = "${var.project}-${var.environment}-${var.aws_region}"
  cluster_name = "${local.name_prefix}-eks-app"

  # Must match eks/k8s/*.yaml
  k8s_namespace       = "sample-app"
  k8s_service_account = "sample-app"

  # Must match LBC_SA in eks/scripts/deploy-app.sh
  lbc_namespace       = "kube-system"
  lbc_service_account = "aws-load-balancer-controller"

  # Folder in the S3 bucket for files uploaded through the app
  upload_prefix = "uploads"

  # Repo layout: <repo>/app, <repo>/eks/k8s, <repo>/eks/scripts (this folder is <repo>/eks/terraform)
  repo_root = abspath("${path.root}/../..")

  common_tags = {
    Project     = var.project
    Environment = var.environment
    Owner       = var.owner
    CreatedBy   = var.created_by
    ManagedBy   = "Terraform"
    Stack       = "eks"
  }
}

module "vpc" {
  source = "./modules/vpc"

  name_prefix = local.name_prefix
  vpc_cidr    = var.vpc_cidr
  azs         = slice(data.aws_availability_zones.available.names, 0, 2)
  database_az = data.aws_availability_zones.available.names[2] # e.g. ap-south-1c
}

module "s3" {
  source = "./modules/s3"

  bucket_name = "${local.name_prefix}-s3-eks-${data.aws_caller_identity.current.account_id}"
}

module "ecr" {
  source = "./modules/ecr"

  name = "${local.name_prefix}-ecr-app"
}

module "eks" {
  source = "./modules/eks"

  cluster_name       = local.cluster_name
  kubernetes_version = var.kubernetes_version
  subnet_ids         = module.vpc.private_subnet_ids

  node_instance_type = var.node_instance_type
  node_desired_size  = var.node_desired_size
  node_min_size      = var.node_min_size
  node_max_size      = var.node_max_size

  app_namespace       = local.k8s_namespace
  app_service_account = local.k8s_service_account
  app_s3_bucket_arn   = module.s3.arn
  app_s3_prefix       = local.upload_prefix
  lbc_namespace       = local.lbc_namespace
  lbc_service_account = local.lbc_service_account

  console_admin_arns = var.console_admin_arns
}

module "rds" {
  source = "./modules/rds"

  name_prefix               = local.name_prefix
  vpc_id                    = module.vpc.vpc_id
  subnet_ids                = module.vpc.database_subnet_ids
  allowed_security_group_id = module.eks.cluster_security_group_id
  engine_version            = var.db_engine_version
  instance_class            = var.db_instance_class
}

module "deployer" {
  source = "./modules/deployer"

  name_prefix   = local.name_prefix
  instance_type = var.deployer_instance_type
  vpc_id        = module.vpc.vpc_id
  subnet_id     = module.vpc.public_subnet_ids[0]
  admin_cidrs   = var.admin_cidrs
  key_file      = "${path.root}/deployer-key.pem"         # gitignored; eks/scripts/lib.sh reads it via the output
  eip_name      = "${local.name_prefix}-eip-eks-deployer" # created by eks/terraform-static

  cluster_name              = module.eks.cluster_name
  cluster_arn               = module.eks.cluster_arn
  cluster_security_group_id = module.eks.cluster_security_group_id
  ecr_repository_arn        = module.ecr.repository_arn
  rds_secret_arn            = module.rds.master_user_secret_arn
}

locals {
  # /etc/eks-deploy.env on the deployer, read by eks/scripts/deploy-app.sh
  # (no secrets: the DB password is read from Secrets Manager at deploy time)
  deploy_env = <<-EOT
    AWS_REGION=${var.aws_region}
    CLUSTER=${module.eks.cluster_name}
    VPC_ID=${module.vpc.vpc_id}
    BUCKET=${module.s3.bucket}
    UPLOAD_PREFIX=${local.upload_prefix}
    ECR_REPO=${module.ecr.repository_url}
    RDS_HOST=${module.rds.address}
    RDS_PORT=${module.rds.port}
    RDS_DATABASE=${module.rds.db_name}
    RDS_SECRET_ARN=${module.rds.master_user_secret_arn}
  EOT
}

module "jenkins" {
  source = "./modules/jenkins"

  host        = module.deployer.public_ip
  private_key = module.deployer.private_key
  instance_id = module.deployer.instance_id
  deploy_env  = local.deploy_env
  repo_url    = var.github_repo_url
  branch      = var.github_branch
  sonar_token = var.sonar_token
}

module "app_deploy" {
  source = "./modules/app-deploy"

  host          = module.deployer.public_ip
  private_key   = module.deployer.private_key
  instance_id   = module.deployer.instance_id
  deploy_env    = local.deploy_env
  app_dir       = "${local.repo_root}/app"
  k8s_dir       = "${local.repo_root}/eks/k8s"
  deploy_script = "${local.repo_root}/eks/scripts/deploy-app.sh"

  # Deploy only after the whole platform exists; on destroy, delete the Ingress (ALB) before any of it
  depends_on = [module.vpc, module.eks, module.rds, module.deployer, module.jenkins]
}
