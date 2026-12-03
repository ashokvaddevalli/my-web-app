# Reference existing GitHub Actions IAM role
data "aws_iam_role" "github_actions" {
  name = "GitHubActions-EKS-Deploy-Role"
}

# EKS access entry for GitHub Actions
resource "aws_eks_access_entry" "github_actions" {
  cluster_name  = module.eks.cluster_name
  principal_arn = data.aws_iam_role.github_actions.arn
  type          = "STANDARD"
}

# Associate EKS access policy
resource "aws_eks_access_policy_association" "github_actions" {
  cluster_name  = module.eks.cluster_name
  principal_arn = aws_eks_access_entry.github_actions.principal_arn

  policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

resource "aws_eks_access_entry" "root_admin" {
  cluster_name  = module.eks.cluster_name
  principal_arn = "arn:aws:iam::987322498844:root"
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "root_admin" {
  cluster_name  = module.eks.cluster_name
  principal_arn = aws_eks_access_entry.root_admin.principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

# Reference existing platform bootstrap IAM role
data "aws_iam_role" "platform_bootstrap" {
  name = "GitHubActions-Platform-Bootstrap-Role"
}

# EKS access entry for platform bootstrap automation
resource "aws_eks_access_entry" "platform_bootstrap" {
  cluster_name  = module.eks.cluster_name
  principal_arn = data.aws_iam_role.platform_bootstrap.arn
  type          = "STANDARD"
}

# Grant Kubernetes cluster administration permissions
resource "aws_eks_access_policy_association" "platform_bootstrap" {
  cluster_name  = module.eks.cluster_name
  principal_arn = aws_eks_access_entry.platform_bootstrap.principal_arn

  policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}
