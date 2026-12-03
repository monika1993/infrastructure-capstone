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

output "logs_bucket_name" {
  description = "Bucket with the load balancer's access logs."
  value       = module.logs_bucket.bucket_id
}

output "alb_dns_name" {
  description = "The load balancer's address (open http://<this> in a browser)."
  value       = module.alb.dns_name
}

output "alb_target_group_names" {
  description = "Blue = live version, green = where CodeDeploy starts a new version."
  value = {
    blue  = module.alb.blue_target_group_name
    green = module.alb.green_target_group_name
  }
}

output "security_group_ids" {
  description = "Firewall IDs per tier."
  value = {
    alb = module.security_groups.alb_security_group_id
    app = module.security_groups.app_security_group_id
    db  = module.security_groups.db_security_group_id
  }
}

output "db_address" {
  description = "Database hostname (private - only reachable inside the VPC)."
  value       = module.rds.address
}

output "db_name" {
  description = "Name of the database inside PostgreSQL."
  value       = module.rds.db_name
}

output "db_master_user_secret_arn" {
  description = "Secrets Manager secret with the database password (the value is never shown here)."
  value       = module.rds.master_user_secret_arn
}

output "ecs_cluster_name" {
  description = "Name of the ECS cluster."
  value       = module.ecs.cluster_name
}

output "ecs_service_name" {
  description = "Name of the ECS service."
  value       = module.ecs.service_name
}

output "ecs_task_definition_family" {
  description = "Family name of the app's recipe (each release adds a revision)."
  value       = module.ecs.task_definition_family
}

output "ecs_log_group_name" {
  description = "CloudWatch log group with the app's output."
  value       = module.ecs.log_group_name
}

output "codedeploy_app_name" {
  description = "CodeDeploy application (the ecs-app pipeline needs it)."
  value       = module.codedeploy.app_name
}

output "codedeploy_deployment_group_name" {
  description = "CodeDeploy deployment group (the ecs-app pipeline needs it)."
  value       = module.codedeploy.deployment_group_name
}

output "github_release_role_arn" {
  description = "Role the ecs-app pipeline logs in with (save it as a variable in that repo)."
  value       = module.codedeploy.github_deploy_role_arn
}

output "cloudfront_domain_name" {
  description = "The site's public HTTPS address (open https://<this>)."
  value       = module.cloudfront.domain_name
}

output "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution."
  value       = module.cloudfront.distribution_id
}

output "waf_edge_name" {
  description = "Name of the edge firewall (WAF in us-east-1)."
  value       = module.waf_edge.web_acl_name
}

output "waf_alb_name" {
  description = "Name of the load balancer's door-check firewall (null when switched off)."
  value       = var.alb_require_origin_header ? module.waf_alb[0].web_acl_name : null
}

output "alarm_names" {
  description = "All CloudWatch alarms for this environment."
  value       = module.monitoring.alarm_names
}

output "dashboard_name" {
  description = "CloudWatch dashboard with the main graphs."
  value       = module.monitoring.dashboard_name
}

output "backup_vault_name" {
  description = "Backup vault (open it in AWS Backup to see the backups)."
  value       = module.backup.vault_name
}

output "backup_role_arn" {
  description = "Role AWS Backup uses (needed for a manual 'backup now' job)."
  value       = module.backup.role_arn
}

output "cloudtrail_name" {
  description = "CloudTrail trail (null when this environment does not own the security guards)."
  value       = var.enable_security_baseline ? module.security_baseline[0].cloudtrail_name : null
}

output "guardduty_detector_id" {
  description = "GuardDuty detector ID (null when switched off here)."
  value       = var.enable_security_baseline ? module.security_baseline[0].guardduty_detector_id : null
}

output "budget_name" {
  description = "Monthly budget (null when switched off here)."
  value       = var.enable_cost_alerts ? module.cost_alerts[0].budget_name : null
}