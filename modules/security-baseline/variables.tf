# -----------------------------------------------------------------------------
# variables.tf (module: security-baseline)
# The questions this module asks. These are ACCOUNT-WIDE guards - create them
# once per AWS account and region (not once per app).
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every name, e.g. 'retailco-ecs-dev'."
  type        = string
}

variable "cloudtrail_bucket_name" {
  description = "S3 bucket for CloudTrail's log files (from the s3 module with allow_cloudtrail_delivery = true)."
  type        = string
}

variable "findings_topic_arn" {
  description = "Where GuardDuty findings are emailed - the alerts topic (from the alerts module). It must allow events.amazonaws.com to publish."
  type        = string
}

variable "findings_min_severity" {
  description = "Only email findings at or above this severity: 1-3.9 low, 4-6.9 medium, 7-8.9 high, 9+ critical."
  type        = number
  default     = 4
}

variable "guardduty_publishing_frequency" {
  description = "How often GuardDuty re-sends updates of an existing finding: FIFTEEN_MINUTES, ONE_HOUR or SIX_HOURS."
  type        = string
  default     = "FIFTEEN_MINUTES"
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}