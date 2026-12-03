# -----------------------------------------------------------------------------
# retailco / prod - Project 3 (ECS Fargate)
# All the settings for this client's PROD environment.
# Planned on every pull request; in this course it is never applied.
# This file grows a little at each step.
# -----------------------------------------------------------------------------

# Who and where
client_name  = "retailco"
project_name = "ecs"
environment  = "prod"
aws_region   = "eu-west-2"
owner        = "platform-team"

additional_tags = {
  CostCentre = "retailco-prod"
}

# Network - prod survives losing a whole AZ
vpc_cidr                 = "10.60.0.0/16" # P1 prod 10.20, P2 prod 10.40 - never overlap
az_count                 = 3
subnet_newbits           = 8        # /24 subnets, 251 IPs each
nat_gateway_mode         = "per_az" # one NAT gateway per AZ - no single point of failure
enable_flow_logs         = true
flow_logs_retention_days = 90


# Encryption - 30 days to change your mind after a destroy
kms_deletion_window_days = 30

# Alerts - who gets the emails (in real life: the team's shared address)
alert_email_addresses = ["monika.rajoriya13@gmail.com", "shashanksen28@gmail.com"]


# Container images - never delete a store that still has images
ecr_repository_names = ["web"]
ecr_force_delete     = false
ecr_max_image_count  = 50


# Logs bucket - never delete logs by accident; keep them a year
logs_bucket_force_destroy = false
logs_bucket_expire_days   = 365

# Firewalls and load balancer
alb_allowed_cidr_blocks = []   # nobody directly - only CloudFront (Step 8 Part B)
app_port                = 80   # nginx in the container
db_port                 = 5432 # PostgreSQL
health_check_path       = "/"
alb_deletion_protection = true # AWS refuses to delete the prod load balancer

# Database - bigger, standby in a second AZ, protected, last backup on destroy
db_engine_version           = "17"
db_instance_class           = "db.t4g.small"
db_allocated_storage_gb     = 20
db_max_allocated_storage_gb = 100
db_name                     = "retail"
db_multi_az                 = true
db_backup_retention_days    = 7
db_deletion_protection      = true
db_skip_final_snapshot      = false
db_apply_immediately        = false

# The app on Fargate - bigger tasks, one per AZ (3), room to grow, no shell access
app_initial_image          = "public.ecr.aws/nginx/nginx:stable"
app_cpu                    = 512  # 0.5 vCPU
app_memory                 = 1024 # MB
app_desired_count          = 3
app_min_count              = 3
app_max_count              = 10
app_cpu_target_percent     = 60
app_log_retention_days     = 90
app_container_insights     = true
app_enable_execute_command = false

# Releases - 10% of users first for 5 minutes, then everyone; old version kept 1 hour
release_deployment_config = "CodeDeployDefault.ECSCanary10Percent5Minutes"
release_blue_wait_minutes = 60

# Who may release to prod: only pipeline jobs running in the ecs-app repo's
# protected "prod" environment (needs approval) - never a plain branch push
release_github_subjects = [
  "repo:retailco-org@359824323/ecs-app@1480810395:environment:prod", # with ID numbers
  "repo:retailco-org/ecs-app:environment:prod",                      # plain form (backup)
]

# Edge firewall + CloudFront - plus SQL-injection rules (the app has a database)
waf_managed_rule_groups = [
  "AWSManagedRulesAmazonIpReputationList",
  "AWSManagedRulesCommonRuleSet",
  "AWSManagedRulesKnownBadInputsRuleSet",
  "AWSManagedRulesSQLiRuleSet",
]
waf_rate_limit_per_5min = 2000
cloudfront_price_class  = "PriceClass_200"


# Lock the load balancer - only CloudFront's addresses, and only OUR distribution
alb_allow_cloudfront_only = true
alb_require_origin_header = true


# Alarms - warn earlier, there is more headroom in prod
alarm_send_ok_emails     = true
alarm_5xx_threshold      = 10
alarm_db_free_storage_gb = 10
alarm_db_cpu_percent     = 70
alarm_app_cpu_percent    = 70
alarm_app_memory_percent = 75


# Backups - every day 03:00 UTC, keep 35 days, never deleted by destroy
backup_schedule       = "cron(0 3 * * ? *)"
backup_retention_days = 35
backup_force_destroy  = false

# Account guards - OFF here: dev already owns them in this shared account.
# In real life prod is its own AWS account: then switch both on, keep the
# trail 365+ days and never let destroy delete it.
enable_security_baseline   = false
trail_bucket_force_destroy = false
trail_log_retention_days   = 365
guardduty_min_severity     = 4

enable_cost_alerts = false
monthly_budget_usd = 500