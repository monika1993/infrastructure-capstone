# ─── Required ───────────────────────────────────────────
variable "bucket_name" {
  description = "Globally unique bucket name (e.g. infra-capstone-dev-logs-639267898581)"
  type        = string
}

# ─── Versioning ─────────────────────────────────────────
variable "versioning_enabled" {
  description = "Keep old versions of objects (recover from accidental deletes/overwrites)"
  type        = bool
  default     = true
}

# ─── Encryption ─────────────────────────────────────────
variable "kms_key_arn" {
  description = "ARN of a KMS key for encryption. If null, uses AWS-managed AES-256 (free). Set for compliance/audit needs."
  type        = string
  default     = null
}

# ─── Lifecycle rules ────────────────────────────────────
variable "lifecycle_rules" {
  description = "List of lifecycle rules. Empty = no rules. Each rule can expire current/old versions or transition to cheaper storage."
  type = list(object({
    id                              = string
    enabled                         = optional(bool, true)
    prefix                          = optional(string, "")
    expire_current_days             = optional(number) # delete current version after N days
    expire_noncurrent_days          = optional(number) # delete old versions after N days
    transition_to_ia_days           = optional(number) # move to Infrequent Access after N days
    transition_to_glacier_days      = optional(number) # move to Glacier after N days
    abort_incomplete_multipart_days = optional(number, 7)
  }))
  default = []
}

# ─── Access logging ─────────────────────────────────────
variable "logging" {
  description = "Server access logging config. Set to null to disable."
  type = object({
    target_bucket = string
    target_prefix = optional(string, "access-logs/")
  })
  default = null
}

# ─── Object ownership ───────────────────────────────────
variable "object_ownership" {
  description = "Controls who owns objects uploaded by other accounts. BucketOwnerEnforced = disables ACLs (recommended)."
  type        = string
  default     = "BucketOwnerEnforced"
}

# ─── Safety ─────────────────────────────────────────────
variable "force_destroy" {
  description = "Allow Terraform to delete a non-empty bucket. KEEP false in prod."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags to apply to the bucket"
  type        = map(string)
  default     = {}
}