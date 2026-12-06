########## EKS control plane ##########

resource "aws_iam_role" "cluster" {
  name = "${var.cluster_name}-role-cluster"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })
}

resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

########## Worker nodes ##########

resource "aws_iam_role" "node" {
  name = "${var.cluster_name}-role-node"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "node" {
  for_each = toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly", # pull the app image from ECR
  ])

  role       = aws_iam_role.node.name
  policy_arn = each.value
}

########## Pod Identity roles ##########

locals {
  pod_identity_trust = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })
}

# App pods: upload files to the S3 bucket, <upload_prefix>/ folder only
resource "aws_iam_role" "app_pod" {
  name               = "${var.cluster_name}-role-app-pod"
  assume_role_policy = local.pod_identity_trust
}

resource "aws_iam_role_policy" "app_pod" {
  name = "app-s3-upload"
  role = aws_iam_role.app_pod.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "UploadToBucket"
      Effect   = "Allow"
      Action   = ["s3:PutObject"]
      Resource = "${var.app_s3_bucket_arn}/${var.app_s3_prefix}/*"
    }]
  })
}

# AWS Load Balancer Controller (creates the ALB for eks/k8s/04-ingress.yaml)
resource "aws_iam_role" "lb_controller" {
  name               = "${var.cluster_name}-role-lbc"
  assume_role_policy = local.pod_identity_trust
}

# Official policy: kubernetes-sigs/aws-load-balancer-controller v3.6.2 docs/install/iam_policy.json
resource "aws_iam_role_policy" "lb_controller" {
  name   = "aws-load-balancer-controller"
  role   = aws_iam_role.lb_controller.id
  policy = file("${path.module}/policies/lb-controller-iam-policy.json")
}
