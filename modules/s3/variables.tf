# -----------------------------------------------------------------------------
# variables.tf (module: s3)
# The questions this module asks. One call of this module = one bucket.
# Need two buckets? Call the module twice with a different bucket_purpose.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in the bucket name, e.g. 'retailco-webapp-dev'."
  type        = string
}

variable "bucket_purpose" {
  description = "Short word saying what the bucket is for, e.g. 'logs' or 'backups'. Becomes part of the bucket name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,11}$", var.bucket_purpose))
    error_message = "bucket_purpose must be 2-12 characters: lowercase letters, numbers or hyphens."
  }
}

variable "force_destroy" {
  description = "Allow 'terraform destroy' to delete the bucket even if it still has files in it. true for dev (easy clean-up), false for prod (safety)."
  type        = bool
  default     = false
}

variable "versioning_enabled" {
  description = "Keep old copies of files when they are changed or deleted, so mistakes can be undone."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "Encryption key to use. Leave null to use S3's own encryption (SSE-S3). NOTE: buckets that receive load balancer logs must stay null - AWS only supports SSE-S3 for those."
  type        = string
  default     = null
}

variable "expire_objects_after_days" {
  description = "Delete files automatically after this many days. 0 = keep forever."
  type        = number
  default     = 0

  validation {
    condition     = var.expire_objects_after_days >= 0
    error_message = "expire_objects_after_days must be 0 or more."
  }
}

variable "noncurrent_versions_expire_after_days" {
  description = "When versioning is on: delete OLD copies of files after this many days."
  type        = number
  default     = 30

  validation {
    condition     = var.noncurrent_versions_expire_after_days >= 1
    error_message = "noncurrent_versions_expire_after_days must be 1 or more."
  }
}

variable "allow_alb_log_delivery" {
  description = "Give the AWS load balancer service permission to write access logs into this bucket."
  type        = bool
  default     = false
}

variable "allow_cloudtrail_delivery" {
  description = "Give CloudTrail permission to write its log files into this bucket (Project 3, security baseline)."
  type        = bool
  default     = false
}

variable "extra_policy_json" {
  description = "Optional extra bucket policy (JSON) for special cases. Merged with the module's own rules. Leave null normally."
  type        = string
  default     = null
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}