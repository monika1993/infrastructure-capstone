# ─── VPC outputs (surfaced from the vpc module) ──────────
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "vpc_cidr_block" {
  description = "CIDR block of the VPC"
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets (used by ALB later)"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets (used by EC2/RDS later)"
  value       = module.vpc.private_subnet_ids
}

output "availability_zones" {
  description = "AZs the VPC spans"
  value       = module.vpc.availability_zones
}

# ─── Convenience outputs ─────────────────────────────────
output "name_prefix" {
  description = "Prefix used in resource names"
  value       = local.name_prefix
}

output "region" {
  description = "AWS region resources are deployed in"
  value       = var.aws_region
}