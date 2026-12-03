# -----------------------------------------------------------------------------
# retailco / dev - Project 3 (ECS Fargate)
# All the settings for this client's DEV environment.
# This file grows a little at each step.
# -----------------------------------------------------------------------------

# Who and where
client_name  = "retailco"
project_name = "ecs"
environment  = "dev"
aws_region   = "eu-west-2"
owner        = "platform-team"

additional_tags = {
  CostCentre = "retailco-dev"
}

# Network - dev is small and cheap
vpc_cidr                 = "10.50.0.0/16" # P1 dev 10.10, P2 dev 10.30 - never overlap
az_count                 = 2
subnet_newbits           = 8        # /24 subnets, 251 IPs each
nat_gateway_mode         = "single" # one NAT gateway - destroy when not practising
enable_flow_logs         = true
flow_logs_retention_days = 7


# Encryption - short safety window for dev, so a destroyed key is gone sooner
kms_deletion_window_days = 7

# Alerts - who gets the emails (the same address you used in Project 1)
alert_email_addresses = ["monika.rajoriya13@gmail.com", "shashanksen28@gmail.com"]


# Container images - destroy may delete stores with images in them (dev only)
ecr_repository_names = ["web"]
ecr_force_delete     = true
ecr_max_image_count  = 10

# Logs bucket - destroy may delete it with files in it; keep logs 30 days
logs_bucket_force_destroy = true
logs_bucket_expire_days   = 30

# Firewalls and load balancer
alb_allowed_cidr_blocks = []   # nobody directly - only CloudFront (Step 8 Part B)
app_port                = 80   # nginx in the container
db_port                 = 5432 # PostgreSQL
health_check_path       = "/"
alb_deletion_protection = false # so destroy works


# Database - smallest size, one AZ, no last backup on destroy
db_engine_version        = "17"
db_instance_class        = "db.t4g.micro"
db_allocated_storage_gb  = 20
db_name                  = "retail"
db_multi_az              = false
db_backup_retention_days = 1
db_deletion_protection   = false
db_skip_final_snapshot   = true
db_apply_immediately     = true

# The app on Fargate - small tasks, one per AZ, shell access for checks
app_initial_image          = "public.ecr.aws/nginx/nginx:stable"
app_cpu                    = 256 # 0.25 vCPU
app_memory                 = 512 # MB
app_desired_count          = 2
app_min_count              = 2
app_max_count              = 3
app_cpu_target_percent     = 60
app_log_retention_days     = 7
app_container_insights     = false
app_enable_execute_command = true

# Releases - everyone moves to the new version at once; old version kept 5 minutes
release_deployment_config = "CodeDeployDefault.ECSAllAtOnce"
release_blue_wait_minutes = 5

# Who may release to dev: the main branch of the ecs-app repo
release_github_subjects = [
  "repo:retailco-org@359824323/ecs-app@1480810395:ref:refs/heads/main", # with ID numbers
  "repo:retailco-org/ecs-app:ref:refs/heads/main",                      # plain form (backup)
]

# Edge firewall + CloudFront - 3 managed rule sets, rate limit, cheapest locations
waf_managed_rule_groups = [
  "AWSManagedRulesAmazonIpReputationList",
  "AWSManagedRulesCommonRuleSet",
  "AWSManagedRulesKnownBadInputsRuleSet",
]
waf_rate_limit_per_5min = 1000
cloudfront_price_class  = "PriceClass_100"


# Lock the load balancer - only CloudFront's addresses, and only OUR distribution
alb_allow_cloudfront_only = true
alb_require_origin_header = true

# Alarms - low error limit, so a bad release is caught quickly
alarm_send_ok_emails     = true
alarm_5xx_threshold      = 5
alarm_db_free_storage_gb = 2
alarm_db_cpu_percent     = 80
alarm_app_cpu_percent    = 80
alarm_app_memory_percent = 80

# Backups - every day 03:00 UTC, keep 7 days, destroy may delete the vault
backup_schedule       = "cron(0 3 * * ? *)"
backup_retention_days = 7
backup_force_destroy  = true

# Account guards - dev owns them (dev and prod share one AWS account here)
enable_security_baseline   = true
trail_bucket_force_destroy = true # dev only: destroy may delete the audit files
trail_log_retention_days   = 30
guardduty_min_severity     = 4

enable_cost_alerts = true
monthly_budget_usd = 30
