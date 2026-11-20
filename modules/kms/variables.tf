# -----------------------------------------------------------------------------
# variables.tf (module: kms)
# The questions this module asks. One call of this module = one key.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in the key's alias (friendly name), e.g. 'retailco-webapp-dev'."
  type        = string
}

variable "description" {
  description = "Plain description shown in the AWS console, e.g. what this key protects."
  type        = string
}

variable "deletion_window_in_days" {
  description = "When the key is destroyed, AWS waits this many days before really deleting it (a safety net to cancel). 7 for dev, 30 for prod."
  type        = number
  default     = 30

  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "deletion_window_in_days must be between 7 and 30."
  }
}

variable "enable_key_rotation" {
  description = "Let AWS automatically replace the key material every year (good security practice, no downtime)."
  type        = bool
  default     = true
}

variable "allow_cloudwatch_logs" {
  description = "Allow CloudWatch Logs in this account and region to use the key, so log groups can be encrypted with it."
  type        = bool
  default     = true
}

variable "service_principals" {
  description = "Other AWS services that may use the key to encrypt/decrypt, e.g. [\"cloudwatch.amazonaws.com\"] so alarms can send to an encrypted alert topic."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}