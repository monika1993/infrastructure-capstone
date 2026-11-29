# -----------------------------------------------------------------------------
# outputs.tf (root)
# Printed at the end of "terraform apply". Also readable any time with
# "terraform output". This file grows a little at each step.
# -----------------------------------------------------------------------------

output "name_prefix" {
  description = "Prefix used in all resource names."
  value       = local.name_prefix
}

output "vpc_id" {
  description = "ID of the VPC."
  value       = module.vpc.vpc_id
}

output "availability_zones" {
  description = "AZs in use."
  value       = module.vpc.availability_zones
}

output "public_subnet_ids" {
  description = "Public subnets (internet-facing load balancers)."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnets (EKS nodes and pods)."
  value       = module.vpc.private_subnet_ids
}

output "nat_gateway_public_ips" {
  description = "Outbound public IPs of the private subnets."
  value       = module.vpc.nat_gateway_public_ips
}

output "kms_key_arn" {
  description = "ARN of the client's encryption key."
  value       = module.kms.key_arn
}

output "kms_key_alias" {
  description = "Friendly name of the key, e.g. alias/retailco-eks-dev."
  value       = module.kms.alias_name
}

output "ecr_repository_urls" {
  description = "App name -> image address (used in the gitops-apps repo)."
  value       = module.ecr.repository_urls
}
output "eks_cluster_name" {
  description = "Name of the EKS cluster."
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "Address of the Kubernetes API."
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_version" {
  description = "Kubernetes version running."
  value       = module.eks.cluster_version
}

output "eks_oidc_provider_arn" {
  description = "IRSA trust link (used in Step 6)."
  value       = module.eks.oidc_provider_arn
}

output "kubeconfig_command" {
  description = "Run this on your laptop to connect kubectl to the cluster."
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}
output "load_balancer_controller_role_arn" {
  description = "IRSA role for the AWS Load Balancer Controller (null if turned off)."
  value       = var.enable_load_balancer_controller ? module.irsa_load_balancer_controller[0].role_arn : null
}

output "eks_managed_addon_versions" {
  description = "EKS managed add-on -> installed version."
  value       = module.eks_addons.managed_addon_versions
}

output "argocd_ui_command" {
  description = "Open the Argo CD screen on your laptop (then browse to https://localhost:8080)."
  value       = "kubectl port-forward svc/argocd-server -n ${module.argocd.namespace} 8080:443"
}