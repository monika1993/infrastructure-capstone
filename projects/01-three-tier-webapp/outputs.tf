# -----------------------------------------------------------------------------
# outputs.tf (root)
# Printed at the end of "terraform apply". Also readable any time with
# "terraform output".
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
  description = "Public subnets (load balancer)."
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnets (app servers)."
  value       = module.vpc.private_subnet_ids
}

output "database_subnet_ids" {
  description = "Database subnets (RDS)."
  value       = module.vpc.database_subnet_ids
}

output "nat_gateway_public_ips" {
  description = "Outbound public IPs of the private subnets."
  value       = module.vpc.nat_gateway_public_ips
}

output "logs_bucket_name" {
  description = "Name of the logs bucket."
  value       = module.logs_bucket.bucket_id
}

output "logs_bucket_arn" {
  description = "ARN of the logs bucket."
  value       = module.logs_bucket.bucket_arn
}

output "kms_key_arn" {
  description = "ARN of the encryption key."
  value       = module.kms.key_arn
}

output "kms_key_alias" {
  description = "Friendly name of the encryption key."
  value       = module.kms.alias_name
}

output "alerts_topic_arn" {
  description = "ARN of the alerts topic (alarms send here)."
  value       = module.alerts.topic_arn
}

output "alb_security_group_id" {
  description = "Security group of the load balancer."
  value       = module.security_groups.alb_security_group_id
}

output "app_security_group_id" {
  description = "Security group of the app servers."
  value       = module.security_groups.app_security_group_id
}

output "db_security_group_id" {
  description = "Security group of the database."
  value       = module.security_groups.db_security_group_id
}

output "website_url" {
  description = "Open this in your browser."
  value       = "http://${module.alb.dns_name}"
}

output "alb_dns_name" {
  description = "DNS name of the load balancer."
  value       = module.alb.dns_name
}

output "blue_target_group_arn" {
  description = "Target group the app servers join."
  value       = module.alb.blue_target_group_arn
}

output "asg_name" {
  description = "Auto Scaling Group running the web servers."
  value       = module.ec2.asg_name
}

output "db_address" {
  description = "Database hostname (private - only reachable from the app servers)."
  value       = module.rds.address
}

output "db_identifier" {
  description = "Database name in AWS."
  value       = module.rds.db_instance_identifier
}

output "db_password_secret_arn" {
  description = "Secrets Manager secret that holds the database admin password."
  value       = module.rds.master_user_secret_arn
}

output "alarm_names" {
  description = "CloudWatch alarms that email the team."
  value       = module.monitoring.alarm_names
}

output "dashboard_name" {
  description = "CloudWatch dashboard with the main graphs."
  value       = module.monitoring.dashboard_name
}