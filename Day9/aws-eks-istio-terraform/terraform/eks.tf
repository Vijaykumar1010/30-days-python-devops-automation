
# EKS Cluster
resource "aws_eks_cluster" "day9" {
  name     = "day9-eks"
  role_arn = aws_iam_role.eks_cluster_role.arn
  version  = "1.36"

  vpc_config {
    subnet_ids = aws_subnet.private[*].id

    endpoint_private_access = true
    endpoint_public_access  = true

    # Restrict API access to your own public IP.
    public_access_cidrs = ["106.51.215.179/32"]
  }

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator"
  ]

  tags = {
    Name    = "day9-eks"
    Project = "day9-eks"
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy
  ]
}

# EKS Managed Add-on - VPC CNI
resource "aws_eks_addon" "vpc_cni" {
  cluster_name  = aws_eks_cluster.day9.name
  addon_name    = "vpc-cni"
  addon_version = "v1.23.3-eksbuild.2"

  resolve_conflicts_on_create = "NONE"

  depends_on = [
    aws_eks_node_group.day9_nodes
  ]
}
# Managed Node Group
resource "aws_eks_node_group" "day9_nodes" {
  cluster_name    = aws_eks_cluster.day9.name
  node_group_name = "day9-managed-nodes"
  node_role_arn   = aws_iam_role.eks_node_role.arn
  subnet_ids      = aws_subnet.private[*].id

  instance_types = ["t3.small"]
  capacity_type  = "ON_DEMAND"

  scaling_config {
    desired_size = 2
    min_size     = 2
    max_size     = 2
  }

  update_config {
    max_unavailable = 1
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_policy,
    aws_iam_role_policy_attachment.eks_cni_policy,
    aws_iam_role_policy_attachment.eks_ecr_policy
  ]
}
