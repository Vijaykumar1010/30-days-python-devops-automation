
# EKS Cluster IAM Role
resource "aws_iam_role" "eks_cluster_role" {
  name = "day9-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "eks.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Project = "day9-eks"
  }
}

# Attach EKS Cluster Policy
resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.eks_cluster_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# EKS Worker Node IAM Role
resource "aws_iam_role" "eks_node_role" {
  name = "day9-eks-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })

  tags = {
    Project = "day9-eks"
  }
}

# Worker Node Policies
resource "aws_iam_role_policy_attachment" "eks_worker_policy" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_cni_policy" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "eks_ecr_policy" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# Get EKS OIDC issuer URL
data "aws_eks_cluster" "day9" {
  name = aws_eks_cluster.day9.name
}

# Remove https:// from the issuer URL
locals {
  oidc_issuer = replace(
    data.aws_eks_cluster.day9.identity[0].oidc[0].issuer,
    "https://",
    ""
  )
}

# Get OIDC TLS certificate information
data "tls_certificate" "eks" {
  url = data.aws_eks_cluster.day9.identity[0].oidc[0].issuer
}

# Register EKS OIDC provider in AWS IAM
resource "aws_iam_openid_connect_provider" "eks" {
  url = data.aws_eks_cluster.day9.identity[0].oidc[0].issuer

  client_id_list = [
    "sts.amazonaws.com"
  ]

  thumbprint_list = [
    data.tls_certificate.eks.certificates[0].sha1_fingerprint
  ]

  tags = {
    Name    = "day9-eks-oidc"
    Project = "day9-eks"
  }
}
# IAM Role for Kubernetes S3 Reader Service Account
resource "aws_iam_role" "s3_reader_role" {
  name = "day9-s3-reader-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Federated = aws_iam_openid_connect_provider.eks.arn
      }

      Action = "sts:AssumeRoleWithWebIdentity"

      Condition = {
        StringEquals = {
          "${local.oidc_issuer}:aud" = "sts.amazonaws.com"
          "${local.oidc_issuer}:sub" = "system:serviceaccount:default:s3-reader"
        }
      }
    }]
  })

  tags = {
    Project = "day9-eks"
    Purpose = "IRSA-S3-Reader"
  }
}

# Attach S3 Read-Only Permission
resource "aws_iam_role_policy_attachment" "s3_reader_policy" {
  role       = aws_iam_role.s3_reader_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
}
