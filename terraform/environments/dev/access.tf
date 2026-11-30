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
