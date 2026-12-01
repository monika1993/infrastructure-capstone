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
  description = "Public subnets (load balancer, NAT gateway)."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnets (Fargate tasks)."
  value       = module.vpc.private_subnet_ids
}

output "database_subnet_ids" {
  description = "Database subnets (no internet route at all)."
  value       = module.vpc.database_subnet_ids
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
  description = "Friendly name of the key, e.g. alias/retailco-ecs-dev."
  value       = module.kms.alias_name
}

output "alerts_topic_arn" {
  description = "ARN of the alerts topic (alarms and security findings send here)."
  value       = module.alerts.topic_arn
}


output "ecr_repository_urls" {
  description = "App name -> image address (the ecs-app pipeline pushes here)."
  value       = module.ecr.repository_urls
}