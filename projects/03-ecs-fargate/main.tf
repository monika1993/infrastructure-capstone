# -----------------------------------------------------------------------------
# main.tf (root) - Project 3: ECS Fargate (production-style)
#
# The root does not create resources directly. It calls modules (re-usable
# building blocks in ../../modules) and passes them values from variables.
#
# Build order for this project (we add one block at a time):
#   1. vpc                        <- added now (same module as Projects 1 and 2)
#   2. kms + alerts               (encryption key, alert emails)
#   3. ecr                        (image store for the app)
#   4. security-groups + alb      (firewalls, load balancer with blue + green)
#   5. rds                        (database, password in Secrets Manager)
#   6. ecs-fargate                (NEW: the app running as containers)
#   7. codedeploy                 (NEW: blue/green releases + the ecs-app repo)
#   8. waf + cloudfront           (NEW: HTTPS address and a firewall at the edge)
#   9. monitoring + backup        (alarms, dashboard; NEW: daily backups)
#  10. security-baseline + cost-alerts   (NEW: CloudTrail, GuardDuty, budgets)
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# Step 1: the network.
# Same vpc module as Projects 1 and 2, nothing new:
#   public subnets ..... the load balancer (and the NAT gateway)
#   private subnets .... the Fargate tasks (the app)
#   database subnets ... the database (Step 5)
# No Kubernetes tags this time - ECS does not need them.
# -----------------------------------------------------------------------------
module "vpc" {
  source = "../../modules/vpc"

  name_prefix              = local.name_prefix
  vpc_cidr                 = var.vpc_cidr
  az_count                 = var.az_count
  subnet_newbits           = var.subnet_newbits
  nat_gateway_mode         = var.nat_gateway_mode
  enable_flow_logs         = var.enable_flow_logs
  flow_logs_retention_days = var.flow_logs_retention_days
}


# -----------------------------------------------------------------------------
# Step 2a: the client's own encryption key.
# Same kms module as Projects 1 and 2. Used from later steps for:
#   - the alert topic (now), the image store (Step 3)
#   - the database and its password (Step 5), the app's log group (Step 6)
# Services that must be able to use the key are fixed for every client, so
# they are written here and not in tfvars:
#   cloudwatch.amazonaws.com - alarms send to the encrypted alert topic (Step 9)
#   events.amazonaws.com     - EventBridge sends security findings to the
#                              alert topic (Step 10)
# -----------------------------------------------------------------------------
module "kms" {
  source = "../../modules/kms"

  name_prefix             = local.name_prefix
  description             = "Encryption key for ${local.name_prefix}: alerts, images, database, secrets and logs"
  deletion_window_in_days = var.kms_deletion_window_days

  service_principals = ["cloudwatch.amazonaws.com", "events.amazonaws.com"]
}

# -----------------------------------------------------------------------------
# Step 2b: alerts - one email "mailbox" (SNS topic) that every alarm and
# security finding sends to. Messages are locked with the key above.
# The same two services may publish to it (alarms + EventBridge).
# -----------------------------------------------------------------------------
module "alerts" {
  source = "../../modules/alerts"

  name_prefix        = local.name_prefix
  email_addresses    = var.alert_email_addresses
  kms_key_arn        = module.kms.key_arn
  publisher_services = ["cloudwatch.amazonaws.com", "events.amazonaws.com"]
}

# -----------------------------------------------------------------------------
# Step 3: private image store for the app (same ecr module as Project 2).
# Images are encrypted with the client's key from Step 2.
# Tags can never be overwritten (IMMUTABLE - the module default), so the
# version CodeDeploy releases (Step 7) is exactly the image that was tested.
# The ecs-app repo's pipeline pushes here (Step 7).
# -----------------------------------------------------------------------------
module "ecr" {
  source = "../../modules/ecr"

  name_prefix      = local.name_prefix
  repository_names = var.ecr_repository_names
  kms_key_arn      = module.kms.key_arn
  force_delete     = var.ecr_force_delete
  max_image_count  = var.ecr_max_image_count
}

# -----------------------------------------------------------------------------
# Step 4a: S3 bucket for the load balancer's access logs (same s3 module as
# Project 1). One line per request, kept for logs_bucket_expire_days.
# kms_key_arn stays empty on purpose: load balancer logs only support S3's
# own encryption (SSE-S3).
# -----------------------------------------------------------------------------
module "logs_bucket" {
  source = "../../modules/s3"

  name_prefix               = local.name_prefix
  bucket_purpose            = "logs"
  force_destroy             = var.logs_bucket_force_destroy
  expire_objects_after_days = var.logs_bucket_expire_days
  allow_alb_log_delivery    = true
}

# -----------------------------------------------------------------------------
# Step 4b: firewalls (same security-groups module as Project 1):
#   internet --80--> [ALB] --app_port--> [app = Fargate tasks] --db_port--> [DB]
#                                              └--443--> AWS services via NAT
# In Step 8 the ALB rule changes to "CloudFront only".
# -----------------------------------------------------------------------------
module "security_groups" {
  source = "../../modules/security-groups"

  name_prefix             = local.name_prefix
  vpc_id                  = module.vpc.vpc_id
  alb_ingress_cidr_blocks = var.alb_allowed_cidr_blocks
  app_port                = var.app_port
  db_port                 = var.db_port
}

# -----------------------------------------------------------------------------
# Step 4c: the load balancer, ready for blue/green releases:
#   target_type "ip" ............. Fargate tasks are reached by their own IP
#   create_green_target_group .... a second, empty "green" group; CodeDeploy
#                                  (Step 7) starts the new version there,
#                                  then switches port 80 from blue to green
# These two are the same for every client of this project, so they are
# written here and not in tfvars.
# -----------------------------------------------------------------------------
module "alb" {
  source = "../../modules/alb"

  name_prefix                = local.name_prefix
  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = module.vpc.public_subnet_ids
  security_group_ids         = [module.security_groups.alb_security_group_id]
  target_port                = var.app_port
  target_type                = "ip"
  create_green_target_group  = true
  health_check_path          = var.health_check_path
  access_logs_bucket         = module.logs_bucket.bucket_id
  enable_deletion_protection = var.alb_deletion_protection

  # The bucket's policy must exist BEFORE the load balancer is created,
  # because AWS tests that it can write logs there.
  depends_on = [module.logs_bucket]
}

# -----------------------------------------------------------------------------
# Step 5: the database - PostgreSQL in the DATABASE subnets, behind the DB
# firewall (same rds module as Project 1).
# Disk and password are locked with the key from Step 2. The password is
# created by AWS and kept in Secrets Manager - it is never in this code.
# The app (Step 6) reads it from Secrets Manager when it starts.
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