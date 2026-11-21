# -----------------------------------------------------------------------------
# variables.tf (module: monitoring)
# The questions this module asks. One call = the alarms and dashboard for one
# environment. The enable_* switches choose which alarms are created.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in alarm and dashboard names, e.g. 'retailco-webapp-dev'."
  type        = string
}

variable "alarm_topic_arn" {
  description = "Where alarms send their emails - the alert topic (from the alerts module)."
  type        = string
}

variable "send_ok_notifications" {
  description = "true = also email when an alarm goes back to OK, so the team knows the problem is over."
  type        = bool
  default     = true
}

# ---- What to watch ----------------------------------------------------------
# The on/off switches decide WHICH alarms exist. They must be plain true/false
# (not "was an ID given?") because IDs of new resources are only known after
# apply, and Terraform must know during plan how many alarms to create.

variable "enable_load_balancer_alarms" {
  description = "true = create the error and server-health alarms (needs alb_arn_suffix and target_group_arn_suffix)."
  type        = bool
  default     = false
}

variable "enable_database_alarms" {
  description = "true = create the database disk and CPU alarms (needs db_instance_identifier)."
  type        = bool
  default     = false
}

variable "alb_arn_suffix" {
  description = "Load balancer to watch (alb module output alb_arn_suffix)."
  type        = string
  default     = null
}

variable "target_group_arn_suffix" {
  description = "Target group to watch for unhealthy servers (alb module output blue_target_group_arn_suffix)."
  type        = string
  default     = null
}

variable "asg_name" {
  description = "Auto Scaling Group shown on the dashboard (ec2 module output asg_name). null = not shown."
  type        = string
  default     = null
}

variable "db_instance_identifier" {
  description = "Database to watch (rds module output db_instance_identifier)."
  type        = string
  default     = null
}

# ---- Thresholds (when should an alarm fire?) --------------------------------

variable "alb_5xx_threshold" {
  description = "Alarm when there are more than this many server errors (HTTP 5xx) in 5 minutes."
  type        = number
  default     = 10
}

variable "unhealthy_host_threshold" {
  description = "Alarm when MORE than this many servers are unhealthy. 0 = alarm as soon as one is unhealthy."
  type        = number
  default     = 0
}

variable "rds_free_storage_threshold_gb" {
  description = "Alarm when the database has less than this many GB of free disk."
  type        = number
  default     = 2
}

variable "rds_cpu_threshold_percent" {
  description = "Alarm when database CPU stays above this percentage."
  type        = number
  default     = 80
}

variable "create_dashboard" {
  description = "Create a CloudWatch dashboard with the main graphs."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Extra tags added to every alarm."
  type        = map(string)
  default     = {}
}