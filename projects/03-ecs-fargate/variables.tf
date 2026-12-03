# -----------------------------------------------------------------------------
# variables.tf (root) - Project 3: ECS Fargate
# Every value that changes between clients or environments is declared here.
# The actual values live in environments/<client>/<env>.tfvars.
# This file grows a little at each step.
# -----------------------------------------------------------------------------

# ---- Who and where ----------------------------------------------------------

variable "client_name" {
  description = "Short client name, lowercase, used in resource names. e.g. 'retailco'."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,14}$", var.client_name))
    error_message = "client_name must be 2-15 chars, lowercase letters, numbers or hyphens, starting with a letter."
  }
}

variable "project_name" {
  description = "Short project name, lowercase, used in resource names. e.g. 'ecs'."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,14}$", var.project_name))
    error_message = "project_name must be 2-15 chars, lowercase letters, numbers or hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Environment name: dev, staging or prod."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "aws_region" {
  description = "AWS region to build in, e.g. 'eu-west-2' (London)."
  type        = string
}

variable "owner" {
  description = "Team or person responsible, added as a tag. e.g. 'platform-team'."
  type        = string
}

variable "additional_tags" {
  description = "Any extra tags to put on every resource, e.g. { CostCentre = \"1234\" }."
  type        = map(string)
  default     = {}
}

# ---- Network (passed to the vpc module) -------------------------------------

variable "vpc_cidr" {
  description = "IP range for the VPC. Must not overlap Projects 1 and 2, e.g. dev 10.50.0.0/16, prod 10.60.0.0/16."
  type        = string
}

variable "az_count" {
  description = "Number of Availability Zones to use (the load balancer and the database need at least 2)."
  type        = number
  default     = 2
}

variable "subnet_newbits" {
  description = "Subnet size. 8 = /24 (251 IPs per subnet). Every Fargate task takes one IP."
  type        = number
  default     = 8
}

variable "nat_gateway_mode" {
  description = "none, single (dev) or per_az (prod). Fargate tasks in private subnets need NAT to reach AWS services and the internet."
  type        = string
  default     = "single"
}

variable "enable_flow_logs" {
  description = "Turn VPC flow logs on or off."
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "Days to keep VPC flow logs."
  type        = number
  default     = 30
}


# ---- Encryption (passed to the kms module) ----------------------------------

variable "kms_deletion_window_days" {
  description = "Days AWS waits before really deleting the key after destroy (7-30). Short for dev, long for prod."
  type        = number
  default     = 30
}

# ---- Alerts (passed to the alerts module) -----------------------------------

variable "alert_email_addresses" {
  description = "Who receives alert emails, e.g. [\"team@retailco.com\"]. Each address must confirm the subscription email from AWS."
  type        = list(string)

  validation {
    condition     = length(var.alert_email_addresses) > 0
    error_message = "Give at least one email address in alert_email_addresses."
  }
}


# ---- Container images (passed to the ecr module) ----------------------------

variable "ecr_repository_names" {
  description = "One image store per app, e.g. [\"web\"]."
  type        = list(string)
  default     = ["web"]
}

variable "ecr_force_delete" {
  description = "true = destroy also deletes stores that still have images (dev). false = destroy stops if images exist (prod safety)."
  type        = bool
  default     = false
}

variable "ecr_max_image_count" {
  description = "Keep only the newest N images per app."
  type        = number
  default     = 30
}

# ---- Logs bucket (passed to the s3 module) ----------------------------------

variable "logs_bucket_force_destroy" {
  description = "Let destroy delete the logs bucket even if it has files in it. true for dev, false for prod."
  type        = bool
  default     = false
}

variable "logs_bucket_expire_days" {
  description = "Delete log files automatically after this many days."
  type        = number
  default     = 90
}

# ---- Firewalls and load balancer --------------------------------------------

variable "alb_allowed_cidr_blocks" {
  description = "Who may reach the load balancer, as IP ranges. [\"0.0.0.0/0\"] = everyone (until Step 8 puts CloudFront in front)."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "app_port" {
  description = "Port the app container listens on. The load balancer sends traffic and health checks here."
  type        = number
  default     = 80
}

variable "db_port" {
  description = "Port the database listens on. 5432 = PostgreSQL."
  type        = number
  default     = 5432
}

variable "health_check_path" {
  description = "Page the load balancer checks on every task, e.g. '/' or '/health'."
  type        = string
  default     = "/"
}

variable "alb_deletion_protection" {
  description = "true = AWS refuses to delete the load balancer. false for dev (so destroy works), true for prod."
  type        = bool
  default     = false
}

# ---- Database (passed to the rds module) ------------------------------------

variable "db_engine_version" {
  description = "PostgreSQL major version, e.g. \"17\"."
  type        = string
  default     = "17"
}

variable "db_instance_class" {
  description = "Database server size, e.g. db.t4g.micro (dev) or db.t4g.small (prod)."
  type        = string
  default     = "db.t4g.micro"
}

variable "db_allocated_storage_gb" {
  description = "Starting database disk size in GB (minimum 20)."
  type        = number
  default     = 20
}

variable "db_max_allocated_storage_gb" {
  description = "Disk may grow automatically up to this size in GB. 0 = no automatic growth."
  type        = number
  default     = 0
}

variable "db_name" {
  description = "Name of the database inside PostgreSQL."
  type        = string
  default     = "retail"
}

variable "db_username" {
  description = "Database admin user name. The password is created by AWS and kept in Secrets Manager."
  type        = string
  default     = "app_admin"
}

variable "db_multi_az" {
  description = "true = standby copy in another AZ that takes over automatically (prod)."
  type        = bool
  default     = false
}

variable "db_backup_retention_days" {
  description = "Days of automatic backups to keep (1-35)."
  type        = number
  default     = 7
}

variable "db_deletion_protection" {
  description = "true = AWS refuses to delete the database (prod)."
  type        = bool
  default     = false
}

variable "db_skip_final_snapshot" {
  description = "true = no last backup on destroy (dev). false = take one (prod)."
  type        = bool
  default     = false
}

variable "db_apply_immediately" {
  description = "true = apply database setting changes now (dev). false = wait for the maintenance window (prod)."
  type        = bool
  default     = false
}

# ---- The app on Fargate (passed to the ecs-fargate module) ------------------

variable "app_initial_image" {
  description = "Image for the FIRST version only. From Step 7, releases bring our own image from ECR."
  type        = string
  default     = "public.ecr.aws/nginx/nginx:stable"
}

variable "app_cpu" {
  description = "CPU per task: 256 = 0.25 vCPU, 512 = 0.5 vCPU, 1024 = 1 vCPU."
  type        = number
  default     = 256
}

variable "app_memory" {
  description = "Memory per task in MB (must fit the CPU, e.g. 256 CPU -> 512-2048 MB)."
  type        = number
  default     = 512
}

variable "app_desired_count" {
  description = "Tasks to start with (must be between min and max)."
  type        = number
  default     = 2
}

variable "app_min_count" {
  description = "Autoscaling never goes below this. 2+ = one task per AZ."
  type        = number
  default     = 2
}

variable "app_max_count" {
  description = "Autoscaling never goes above this."
  type        = number
  default     = 4
}

variable "app_cpu_target_percent" {
  description = "Autoscaling keeps the average CPU of the tasks near this number."
  type        = number
  default     = 60
}

variable "app_log_retention_days" {
  description = "Days to keep the app's logs."
  type        = number
  default     = 30
}

variable "app_container_insights" {
  description = "true = extra per-task CPU/memory metrics (costs a little). On for prod."
  type        = bool
  default     = false
}

variable "app_enable_execute_command" {
  description = "true = allow a shell inside a running container for checks (dev). false for prod."
  type        = bool
  default     = false
}

# ---- Releases (passed to the codedeploy module) -----------------------------

variable "release_deployment_config" {
  description = "How fast users move to a new version: CodeDeployDefault.ECSAllAtOnce (dev) or CodeDeployDefault.ECSCanary10Percent5Minutes (prod)."
  type        = string
  default     = "CodeDeployDefault.ECSAllAtOnce"
}

variable "release_blue_wait_minutes" {
  description = "Minutes the old version is kept after a release (instant rollback window)."
  type        = number
  default     = 5
}

variable "release_github_subjects" {
  description = "Which GitHub repo/branch/environment may release, as OIDC 'sub' values. Empty = no pipeline role."
  type        = list(string)
  default     = []
}

# ---- Edge firewall + CloudFront (passed to the waf and cloudfront modules) --

variable "waf_managed_rule_groups" {
  description = "AWS-managed rule sets on the edge firewall (about $1/month each)."
  type        = list(string)
  default = [
    "AWSManagedRulesAmazonIpReputationList", # addresses known for attacks/bots
    "AWSManagedRulesCommonRuleSet",          # common web attacks (OWASP top 10 style)
    "AWSManagedRulesKnownBadInputsRuleSet",  # e.g. Log4j, bad paths
  ]
}

variable "waf_rate_limit_per_5min" {
  description = "Block one IP address after this many requests in 5 minutes. 0 = no limit."
  type        = number
  default     = 1000
}

variable "cloudfront_price_class" {
  description = "CloudFront locations: PriceClass_100 (Europe + North America), PriceClass_200, PriceClass_All."
  type        = string
  default     = "PriceClass_100"
}

# ---- Lock the load balancer to CloudFront (Step 8 Part B) -------------------

variable "alb_allow_cloudfront_only" {
  description = "true = only CloudFront's addresses may reach the load balancer (set alb_allowed_cidr_blocks = [] too)."
  type        = bool
  default     = false
}

variable "alb_require_origin_header" {
  description = "true = the load balancer's firewall (WAF) only lets in requests with OUR CloudFront's secret header."
  type        = bool
  default     = false
}

# ---- Alarms and dashboard (passed to the monitoring module) -----------------

variable "alarm_send_ok_emails" {
  description = "true = also email when an alarm goes back to OK."
  type        = bool
  default     = true
}

variable "alarm_5xx_threshold" {
  description = "Alarm (and stop a release) when there are more than this many website errors (HTTP 5xx) in 5 minutes."
  type        = number
  default     = 10
}

variable "alarm_db_free_storage_gb" {
  description = "Alarm when the database has less than this many GB of free disk."
  type        = number
  default     = 2
}

variable "alarm_db_cpu_percent" {
  description = "Alarm when database CPU stays above this percentage for 15 minutes."
  type        = number
  default     = 80
}

variable "alarm_app_cpu_percent" {
  description = "Alarm when the app containers' CPU stays above this percentage for 10 minutes."
  type        = number
  default     = 80
}

variable "alarm_app_memory_percent" {
  description = "Alarm when the app containers' memory stays above this percentage for 10 minutes."
  type        = number
  default     = 80
}

# ---- Backups (passed to the backup module) ----------------------------------

variable "backup_schedule" {
  description = "When the daily backup runs, AWS cron format in UTC, e.g. \"cron(0 3 * * ? *)\" = every day at 03:00."
  type        = string
  default     = "cron(0 3 * * ? *)"
}

variable "backup_retention_days" {
  description = "Keep each backup this many days."
  type        = number
  default     = 35
}

variable "backup_force_destroy" {
  description = "true = destroy deletes the vault even with backups inside (dev). false = protect them (prod)."
  type        = bool
  default     = false
}

# ---- Account security guards (security-baseline + its bucket) ---------------

variable "enable_security_baseline" {
  description = "true = this environment owns the account-wide CloudTrail + GuardDuty. Only ONE environment per AWS account."
  type        = bool
  default     = false
}

variable "trail_bucket_force_destroy" {
  description = "true = destroy deletes the CloudTrail bucket with its files (dev). false = keep the audit trail (prod)."
  type        = bool
  default     = false
}

variable "trail_log_retention_days" {
  description = "Delete CloudTrail log files after this many days."
  type        = number
  default     = 365
}

variable "guardduty_min_severity" {
  description = "Email GuardDuty findings at or above this severity (4 = medium and up)."
  type        = number
  default     = 4
}

# ---- Cost guard (cost-alerts) -------------------------------------------------

variable "enable_cost_alerts" {
  description = "true = this environment owns the account's monthly budget emails. Only ONE environment per AWS account."
  type        = bool
  default     = false
}

variable "monthly_budget_usd" {
  description = "Monthly spending limit for the whole AWS account, in US dollars."
  type        = number
  default     = 50
}