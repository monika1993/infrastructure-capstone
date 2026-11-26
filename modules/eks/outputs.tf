# -----------------------------------------------------------------------------
# outputs.tf (module: eks)
# Values this module hands back. The helm provider (Step 6) uses the endpoint
# and certificate to connect; the irsa module uses the OIDC values.
# -----------------------------------------------------------------------------

output "cluster_name" {
  description = "Name of the cluster."
  value       = aws_eks_cluster.this.name
}

output "cluster_arn" {
  description = "Full AWS address of the cluster."
  value       = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  description = "Address of the Kubernetes API (what kubectl and helm talk to)."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority_data" {
  description = "The cluster's certificate (base64), so clients can trust the API address."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_version" {
  description = "Kubernetes version running."
  value       = aws_eks_cluster.this.version
}

output "cluster_security_group_id" {
  description = "Security group EKS created for the control plane and nodes."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "oidc_provider_arn" {
  description = "ARN of the IRSA trust link (null if enable_irsa = false)."
  value       = var.enable_irsa ? aws_iam_openid_connect_provider.this[0].arn : null
}

output "oidc_issuer" {
  description = "The cluster's token issuer without https://, e.g. oidc.eks.eu-west-2.amazonaws.com/id/ABC123 (used in IRSA trust rules)."
  value       = replace(aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://", "")
}

output "node_role_name" {
  description = "Name of the worker nodes' IAM role."
  value       = aws_iam_role.node.name
}

output "node_group_name" {
  description = "Name of the managed node group."
  value       = aws_eks_node_group.default.node_group_name
}