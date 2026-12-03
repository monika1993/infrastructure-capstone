# -----------------------------------------------------------------------------
# variables.tf (module: backup)
# The questions this module asks. One call = one backup vault + one daily
# backup plan for the resources you list.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every name, e.g. 'retailco-ecs-dev'."
  type        = string
}

variable "resource_arns" {
  description = "What to back up, e.g. [database ARN]. Any AWS Backup-supported resource works (RDS, EFS, DynamoDB, EBS...)."
  type        = list(string)
}

variable "kms_key_arn" {
  description = "Key that encrypts the backup vault (from the kms module)."
  type        = string
  default     = null
}

variable "schedule" {
  description = "When the backup runs, in AWS cron format (UTC). Default: every day at 03:00."
  type        = string
  default     = "cron(0 3 * * ? *)"
}

variable "start_window_minutes" {
  description = "The backup must START within this many minutes of the scheduled time."
  type        = number
  default     = 60
}

variable "completion_window_minutes" {
  description = "The backup must FINISH within this many minutes, or it is marked failed."
  type        = number
  default     = 180
}

variable "retention_days" {
  description = "Delete each backup automatically after this many days."
  type        = number
  default     = 35
}

variable "force_destroy" {
  description = "true = destroy also deletes the vault when it still holds backups (dev). false = destroy stops (prod safety)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}