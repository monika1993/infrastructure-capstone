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