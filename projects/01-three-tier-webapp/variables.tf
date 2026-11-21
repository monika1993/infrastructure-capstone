# -----------------------------------------------------------------------------
# variables.tf (root)
# Every value that changes between clients or environments is declared here.
# The actual values live in environments/<client>/<env>.tfvars.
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
  description = "Short project name, lowercase, used in resource names. e.g. 'webapp'."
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
  description = "IP range for the VPC. Use a different range per environment, e.g. dev 10.10.0.0/16, prod 10.20.0.0/16."
  type        = string
}

variable "az_count" {
  description = "Number of Availability Zones to use (2 or more)."
  type        = number
  default     = 2
}

variable "nat_gateway_mode" {
  description = "none, single (dev) or per_az (prod)."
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

# ---- Storage (passed to the s3 module) --------------------------------------

variable "logs_bucket_force_destroy" {
  description = "Let 'terraform destroy' delete the logs bucket even if it has files in it. true for dev, false for prod."
  type        = bool
  default     = false
}

variable "logs_bucket_expire_days" {
  description = "Delete log files automatically after this many days."
  type        = number
  default     = 90
}

# ---- Encryption (passed to the kms module) ----------------------------------

variable "kms_deletion_window_days" {
  description = "Days AWS waits before really deleting the key after destroy (7 to 30). Short for dev, long for prod."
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

# ---- Firewalls (passed to the security-groups module) -----------------------

variable "alb_allowed_cidr_blocks" {
  description = "Who may reach the website, as IP ranges. [\"0.0.0.0/0\"] = everyone. Use [\"<your IP>/32\"] to keep dev private."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "alb_ingress_ports" {
  description = "Ports the load balancer accepts. [80] for HTTP. Add 443 once the client has a domain and certificate."
  type        = list(number)
  default     = [80]
}

variable "app_port" {
  description = "Port the app servers listen on (same for every environment of this app)."
  type        = number
  default     = 80
}

variable "db_port" {
  description = "Port the database listens on. 5432 = PostgreSQL."
  type        = number
  default     = 5432
}

# ---- Load balancer (passed to the alb module) -------------------------------

variable "health_check_path" {
  description = "Page the load balancer checks on every server, e.g. '/' or '/health'."
  type        = string
  default     = "/"
}

variable "alb_deletion_protection" {
  description = "true = AWS refuses to delete the load balancer. false for dev (so destroy works), true for prod."
  type        = bool
  default     = false
}

# ---- Web servers (passed to the ec2 module) ---------------------------------

variable "instance_type" {
  description = "Server size, e.g. t3.micro (dev) or t3.small (prod)."
  type        = string
  default     = "t3.micro"
}

variable "asg_min_size" {
  description = "Fewest web servers. 2 or more so the site survives losing a server or an AZ."
  type        = number
  default     = 2
}

variable "asg_max_size" {
  description = "Most web servers when busy."
  type        = number
  default     = 4
}

variable "asg_desired_capacity" {
  description = "Web servers to start with."
  type        = number
  default     = 2
}

variable "cpu_target_percent" {
  description = "Auto scaling keeps average CPU near this percentage."
  type        = number
  default     = 60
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
  default     = "webapp"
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
  description = "true = apply database setting changes now (dev). false = wait for maintenance window (prod)."
  type        = bool
  default     = false
}

# ---- Monitoring (passed to the monitoring module) ---------------------------

variable "alb_5xx_alarm_threshold" {
  description = "Email the team when there are more than this many website errors (HTTP 5xx) in 5 minutes."
  type        = number
  default     = 10
}

variable "db_free_storage_alarm_gb" {
  description = "Email the team when the database has less than this many GB of free disk."
  type        = number
  default     = 2
}