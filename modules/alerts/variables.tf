# -----------------------------------------------------------------------------
# variables.tf (module: alerts)
# The questions this module asks. One call of this module = one alert topic
# (one "mailbox" that alarms send to) plus the people who receive its emails.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in the topic name, e.g. 'retailco-webapp-dev' -> 'retailco-webapp-dev-alerts'."
  type        = string
}

variable "email_addresses" {
  description = "Email addresses that receive the alerts. Each person must click the confirmation link AWS sends them."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for e in var.email_addresses : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])
    error_message = "Every entry in email_addresses must be a valid email address, e.g. team@example.com."
  }
}

variable "kms_key_arn" {
  description = "Encryption key for the messages (from the kms module). Leave null for no encryption."
  type        = string
  default     = null
}

variable "publisher_services" {
  description = "AWS services allowed to send messages to this topic. CloudWatch alarms need 'cloudwatch.amazonaws.com'."
  type        = list(string)
  default     = ["cloudwatch.amazonaws.com"]
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}