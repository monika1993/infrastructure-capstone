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

  # Step 8 Part B: "CloudFront only" - AWS's list of CloudFront's own
  # addresses (looked up below) may reach the load balancer.
  alb_ingress_prefix_list_ids = var.alb_allow_cloudfront_only ? [data.aws_ec2_managed_prefix_list.cloudfront.id] : []
}

# AWS keeps this list of CloudFront's addresses up to date for us.
data "aws_ec2_managed_prefix_list" "cloudfront" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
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

# -----------------------------------------------------------------------------
# Step 6: the app, running as containers on Fargate (NEW ecs-fargate module).
#   - tasks run in the PRIVATE subnets behind the "app" firewall
#   - the first version joins the BLUE target group of the load balancer
#   - database address/name/port are passed as plain settings
#   - database user and password are read from Secrets Manager when a task
#     starts (":password::" = the "password" field of the secret)
#   - releases are blue/green with CodeDeploy (Step 7), fixed for this
#     project, so the module default (CODE_DEPLOY) is kept
# The first image is public nginx - our own image arrives in Step 7.
# -----------------------------------------------------------------------------
module "ecs" {
  source = "../../modules/ecs-fargate"

  name_prefix     = local.name_prefix
  container_name  = "web"
  container_image = var.app_initial_image
  container_port  = var.app_port
  cpu             = var.app_cpu
  memory          = var.app_memory

  environment = {
    APP_ENV = var.environment
    DB_HOST = module.rds.address
    DB_PORT = tostring(var.db_port)
    DB_NAME = module.rds.db_name
  }

  secrets = {
    DB_USERNAME = "${module.rds.master_user_secret_arn}:username::"
    DB_PASSWORD = "${module.rds.master_user_secret_arn}:password::"
  }
  secret_arns = [module.rds.master_user_secret_arn]

  subnet_ids         = module.vpc.private_subnet_ids
  security_group_ids = [module.security_groups.app_security_group_id]
  target_group_arn   = module.alb.blue_target_group_arn

  desired_count      = var.app_desired_count
  min_count          = var.app_min_count
  max_count          = var.app_max_count
  cpu_target_percent = var.app_cpu_target_percent

  kms_key_arn            = module.kms.key_arn
  log_retention_days     = var.app_log_retention_days
  container_insights     = var.app_container_insights
  enable_execute_command = var.app_enable_execute_command

  # The target group must already be attached to the load balancer's
  # port 80 listener, otherwise ECS refuses to create the service.
  depends_on = [module.alb]
}

# -----------------------------------------------------------------------------
# Step 7: blue/green releases with CodeDeploy (NEW codedeploy module).
#   - CodeDeploy starts a new version in GREEN, checks it, then switches
#     port 80 from blue to green; failure = automatic rollback
#   - the ecs-app repo's pipeline gets its own role (OIDC, no keys) that may
#     only push to our image store, add a recipe revision handing over our
#     two app roles, and start a release in our deployment group
# -----------------------------------------------------------------------------
module "codedeploy" {
  source = "../../modules/codedeploy"

  name_prefix             = local.name_prefix
  ecs_cluster_name        = module.ecs.cluster_name
  ecs_service_name        = module.ecs.service_name
  listener_arns           = [module.alb.http_listener_arn]
  blue_target_group_name  = module.alb.blue_target_group_name
  green_target_group_name = module.alb.green_target_group_name

  deployment_config_name        = var.release_deployment_config
  blue_termination_wait_minutes = var.release_blue_wait_minutes

  # Step 9: if the website starts returning errors during a release,
  # CodeDeploy stops it and puts the old version back.
  rollback_alarm_names = module.monitoring.release_rollback_alarm_names

  github_deploy_subjects = var.release_github_subjects
  ecr_repository_arn     = module.ecr.repository_arns["web"]
  pass_role_arns         = [module.ecs.execution_role_arn, module.ecs.task_role_arn]
}

# -----------------------------------------------------------------------------
# Step 8a: the edge firewall (NEW waf module) - in front of CloudFront.
# AWS only accepts a CloudFront firewall in us-east-1, so this module uses
# the second provider block ("aws.us_east_1" in providers.tf).
#   - managed rule sets: known attacks (bad inputs, XSS, bad IP addresses...)
#   - rate limit: one IP address sending too many requests gets blocked
# -----------------------------------------------------------------------------
module "waf_edge" {
  source = "../../modules/waf"
  providers = {
    aws = aws.us_east_1
  }

  name_prefix         = "${local.name_prefix}-edge"
  scope               = "CLOUDFRONT"
  managed_rule_groups = var.waf_managed_rule_groups
  rate_limit_per_5min = var.waf_rate_limit_per_5min
}

# -----------------------------------------------------------------------------
# Step 8b: CloudFront (NEW cloudfront module) - the public HTTPS address.
#   user --HTTPS--> CloudFront (+ edge firewall) --HTTP + secret header--> ALB
# Free *.cloudfront.net certificate, http -> https, security headers, no cache.
# -----------------------------------------------------------------------------
module "cloudfront" {
  source = "../../modules/cloudfront"

  name_prefix        = local.name_prefix
  origin_domain_name = module.alb.dns_name
  web_acl_arn        = module.waf_edge.web_acl_arn
  price_class        = var.cloudfront_price_class
}

# -----------------------------------------------------------------------------
# Step 8 Part B: the door check (same waf module, REGIONAL, London).
# The load balancer's own firewall blocks EVERY request, except those that
# carry the secret header only OUR CloudFront distribution knows.
#   firewall rule (security group) . only CloudFront's addresses get in
#   door check (this WAF) .......... and only OUR distribution, not anyone
#                                    else's CloudFront
# -----------------------------------------------------------------------------
module "waf_alb" {
  count  = var.alb_require_origin_header ? 1 : 0
  source = "../../modules/waf"

  name_prefix             = "${local.name_prefix}-alb"
  scope                   = "REGIONAL"
  required_header_name    = module.cloudfront.origin_verify_header_name
  required_header_value   = module.cloudfront.origin_verify_header_value
  associate_resource_arns = [module.alb.alb_arn]
}

# -----------------------------------------------------------------------------
# Step 9: alarms + dashboard (same monitoring module as Project 1, with new
# ECS alarms). Every alarm emails the alerts topic from Step 2.
#   load balancer . website errors (5xx) - these two also stop a bad release
#   database ...... low disk, high CPU
#   app (ECS) ..... high CPU, high memory
# Target-group alarms are OFF: with blue/green, the idle colour has no tasks
# on purpose, so "no healthy servers" would always be true for it.
# -----------------------------------------------------------------------------
module "monitoring" {
  source = "../../modules/monitoring"

  name_prefix           = local.name_prefix
  alarm_topic_arn       = module.alerts.topic_arn
  send_ok_notifications = var.alarm_send_ok_emails

  enable_load_balancer_alarms = true
  enable_target_group_alarms  = false
  alb_arn_suffix              = module.alb.alb_arn_suffix

  enable_database_alarms = true
  db_instance_identifier = module.rds.db_instance_identifier

  enable_ecs_alarms = true
  ecs_cluster_name  = module.ecs.cluster_name
  ecs_service_name  = module.ecs.service_name

  alb_5xx_threshold             = var.alarm_5xx_threshold
  rds_free_storage_threshold_gb = var.alarm_db_free_storage_gb
  rds_cpu_threshold_percent     = var.alarm_db_cpu_percent
  ecs_cpu_threshold_percent     = var.alarm_app_cpu_percent
  ecs_memory_threshold_percent  = var.alarm_app_memory_percent
}

# -----------------------------------------------------------------------------
# Step 9 Part B: daily backups (NEW backup module).
# AWS Backup copies the database every day into its own vault, encrypted
# with the client's key, and deletes each copy after backup_retention_days.
# -----------------------------------------------------------------------------
module "backup" {
  source = "../../modules/backup"

  name_prefix    = local.name_prefix
  resource_arns  = [module.rds.db_instance_arn]
  kms_key_arn    = module.kms.key_arn
  schedule       = var.backup_schedule
  retention_days = var.backup_retention_days
  force_destroy  = var.backup_force_destroy
}

# -----------------------------------------------------------------------------
# Step 10a: account security guards (NEW security-baseline module).
#   CloudTrail .. who did what, when - every region, files in their own bucket
#   GuardDuty ... threat detection; findings are emailed via the alerts topic
# ACCOUNT-WIDE: only ONE environment per AWS account may switch these on
# (enable_security_baseline). Here dev and prod share one account, so dev
# owns them; in real life prod has its own account and its own guards.
# -----------------------------------------------------------------------------
module "trail_bucket" {
  count  = var.enable_security_baseline ? 1 : 0
  source = "../../modules/s3"

  name_prefix               = local.name_prefix
  bucket_purpose            = "cloudtrail"
  force_destroy             = var.trail_bucket_force_destroy
  expire_objects_after_days = var.trail_log_retention_days
  allow_cloudtrail_delivery = true
}

module "security_baseline" {
  count  = var.enable_security_baseline ? 1 : 0
  source = "../../modules/security-baseline"

  name_prefix            = local.name_prefix
  cloudtrail_bucket_name = module.trail_bucket[0].bucket_id
  findings_topic_arn     = module.alerts.topic_arn
  findings_min_severity  = var.guardduty_min_severity

  # The bucket's policy must exist before CloudTrail checks it.
  depends_on = [module.trail_bucket]
}

# -----------------------------------------------------------------------------
# Step 10b: cost guard (NEW cost-alerts module) - a monthly budget that emails
# at 50%, 80% and 100% of the limit, and early when the forecast goes over.
# Also account-wide, so also switched on in one environment only.
# -----------------------------------------------------------------------------
module "cost_alerts" {
  count  = var.enable_cost_alerts ? 1 : 0
  source = "../../modules/cost-alerts"

  name_prefix       = local.name_prefix
  monthly_limit_usd = var.monthly_budget_usd
  email_addresses   = var.alert_email_addresses
}