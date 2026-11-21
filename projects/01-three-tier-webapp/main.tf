# -----------------------------------------------------------------------------
# main.tf (root) - Project 1: three-tier web app
#
# The root does not create resources directly. It calls modules (re-usable
# building blocks in ../../modules) and passes them values from variables.
#
# Build order for this project (we add one block at a time):
#   1. vpc        <- added now
#   2. s3         (next step)
#   3. ... (kms, alerts, security-groups, alb, ec2, rds, monitoring, github-oidc)
# -----------------------------------------------------------------------------

module "vpc" {
  source = "../../modules/vpc"

  name_prefix              = local.name_prefix
  vpc_cidr                 = var.vpc_cidr
  az_count                 = var.az_count
  nat_gateway_mode         = var.nat_gateway_mode
  enable_flow_logs         = var.enable_flow_logs
  flow_logs_retention_days = var.flow_logs_retention_days
}

# -----------------------------------------------------------------------------
# Step 2: S3 bucket for logs (the load balancer will write its access logs
# here in step 6). The same s3 module can be called again with a different
# name and bucket_purpose whenever we need another bucket.
# -----------------------------------------------------------------------------
module "logs_bucket" {
  source = "../../modules/s3"

  name_prefix               = local.name_prefix
  bucket_purpose            = "logs"
  force_destroy             = var.logs_bucket_force_destroy
  expire_objects_after_days = var.logs_bucket_expire_days
  allow_alb_log_delivery    = true
  # kms_key_arn stays empty on purpose: load balancer logs only support
  # S3's own encryption (SSE-S3).
}

# -----------------------------------------------------------------------------
# Step 3: KMS key - the client's own encryption key. Used later to lock the
# database and its password (step 8) and the alert topic (step 4).
# -----------------------------------------------------------------------------
module "kms" {
  source = "../../modules/kms"

  name_prefix             = local.name_prefix
  description             = "Encryption key for ${local.name_prefix}: database, secrets and alerts"
  deletion_window_in_days = var.kms_deletion_window_days

  # CloudWatch alarms must be able to use the key to send to the encrypted
  # alert topic (step 4). This is the same for every client, so it lives here.
  service_principals = ["cloudwatch.amazonaws.com"]
}

# -----------------------------------------------------------------------------
# Step 4: Alerts - one email "mailbox" (SNS topic) that every alarm sends to.
# Messages are locked with the KMS key from step 3.
# -----------------------------------------------------------------------------
module "alerts" {
  source = "../../modules/alerts"

  name_prefix     = local.name_prefix
  email_addresses = var.alert_email_addresses
  kms_key_arn     = module.kms.key_arn
}

# -----------------------------------------------------------------------------
# Step 5: Security groups - one firewall per tier. Each tier only accepts
# traffic from the tier above it: internet -> ALB -> app -> database.
# -----------------------------------------------------------------------------
module "security_groups" {
  source = "../../modules/security-groups"

  name_prefix             = local.name_prefix
  vpc_id                  = module.vpc.vpc_id
  alb_ingress_ports       = var.alb_ingress_ports
  alb_ingress_cidr_blocks = var.alb_allowed_cidr_blocks
  app_port                = var.app_port
  db_port                 = var.db_port
}

# -----------------------------------------------------------------------------
# Step 6: Load balancer - the front door. Sits in the public subnets, uses the
# ALB security group, writes access logs to the logs bucket (step 2).
# -----------------------------------------------------------------------------
module "alb" {
  source = "../../modules/alb"

  name_prefix                = local.name_prefix
  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = module.vpc.public_subnet_ids
  security_group_ids         = [module.security_groups.alb_security_group_id]
  target_port                = var.app_port
  health_check_path          = var.health_check_path
  access_logs_bucket         = module.logs_bucket.bucket_id
  enable_deletion_protection = var.alb_deletion_protection

  # The bucket's policy must exist BEFORE the load balancer is created,
  # because AWS tests that it can write logs there. This line makes sure
  # the whole logs bucket module is finished first.
  depends_on = [module.logs_bucket]
}

# -----------------------------------------------------------------------------
# Step 7: Web servers - a self-healing group of identical servers in the
# PRIVATE subnets, behind the load balancer. No SSH keys: log in with
# Session Manager.
# -----------------------------------------------------------------------------
module "ec2" {
  source = "../../modules/ec2"

  name_prefix        = local.name_prefix
  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.security_groups.app_security_group_id]
  target_group_arns  = [module.alb.blue_target_group_arn]
  instance_type      = var.instance_type
  min_size           = var.asg_min_size
  max_size           = var.asg_max_size
  desired_capacity   = var.asg_desired_capacity
  cpu_target_percent = var.cpu_target_percent
  app_port           = var.app_port
  app_name           = var.project_name
  environment        = var.environment

  # Step 8: show and check the database on the demo page, and let the
  # servers read the database password from Secrets Manager.
  db_host = module.rds.address
  db_port = var.db_port
  additional_policies = {
    "read-db-secret" = module.rds.read_secret_policy_json
  }

  # Servers launched by Auto Scaling do not get the provider's default tags,
  # so we pass them here - every server then shows client, environment, owner.
  tags = local.common_tags
}


# -----------------------------------------------------------------------------
# Step 8: Database - PostgreSQL in the DATABASE subnets, behind the DB guard.
# Disk and password are locked with the KMS key (step 3). The password is
# created by AWS and kept in Secrets Manager - it is never in this code.
# -----------------------------------------------------------------------------
module "rds" {
  source = "../../modules/rds"

  name_prefix              = local.name_prefix
  subnet_ids               = module.vpc.database_subnet_ids
  security_group_ids       = [module.security_groups.db_security_group_id]
  engine_version           = var.db_engine_version
  instance_class           = var.db_instance_class
  allocated_storage_gb     = var.db_allocated_storage_gb
  max_allocated_storage_gb = var.db_max_allocated_storage_gb
  db_name                  = var.db_name
  master_username          = var.db_username
  port                     = var.db_port
  kms_key_arn              = module.kms.key_arn
  multi_az                 = var.db_multi_az
  backup_retention_days    = var.db_backup_retention_days
  deletion_protection      = var.db_deletion_protection
  skip_final_snapshot      = var.db_skip_final_snapshot
  apply_immediately        = var.db_apply_immediately
}


# -----------------------------------------------------------------------------
# Step 9: Monitoring - alarms that email the team (via the alerts topic, step 4)
# when there are errors, unhealthy servers or low database disk, plus a
# dashboard with the main graphs.
# -----------------------------------------------------------------------------
module "monitoring" {
  source = "../../modules/monitoring"

  name_prefix                 = local.name_prefix
  alarm_topic_arn             = module.alerts.topic_arn
  enable_load_balancer_alarms = true
  enable_database_alarms      = true
  alb_arn_suffix              = module.alb.alb_arn_suffix
  target_group_arn_suffix     = module.alb.blue_target_group_arn_suffix
  asg_name                    = module.ec2.asg_name
  db_instance_identifier      = module.rds.db_instance_identifier

  alb_5xx_threshold             = var.alb_5xx_alarm_threshold
  rds_free_storage_threshold_gb = var.db_free_storage_alarm_gb
}