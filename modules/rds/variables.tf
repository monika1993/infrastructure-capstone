# -----------------------------------------------------------------------------
# variables.tf (module: rds)
# The questions this module asks. One call = one PostgreSQL database whose
# admin password is created by AWS and kept in Secrets Manager.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every name, e.g. 'retailco-webapp-dev' -> database 'retailco-webapp-dev-db'."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets the database may live in - the DATABASE subnets (at least 2 AZs)."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "subnet_ids needs at least 2 subnets in different AZs (AWS requires this for RDS)."
  }
}

variable "security_group_ids" {
  description = "Security groups for the database (the DB guard from the security-groups module)."
  type        = list(string)
}

variable "engine_version" {
  description = "PostgreSQL major version, e.g. '17'. AWS picks the newest minor version and keeps it patched."
  type        = string
  default     = "17"

  validation {
    condition     = can(regex("^[0-9]+$", var.engine_version))
    error_message = "engine_version must be a major version number only, e.g. \"17\"."
  }
}

variable "instance_class" {
  description = "Database server size, e.g. db.t4g.micro (dev) or db.t4g.small (prod)."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage_gb" {
  description = "Starting disk size in GB."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage_gb >= 20
    error_message = "allocated_storage_gb must be at least 20."
  }
}

variable "max_allocated_storage_gb" {
  description = "Disk can grow automatically up to this size in GB. 0 = no automatic growth."
  type        = number
  default     = 0
}

variable "db_name" {
  description = "Name of the first database created inside PostgreSQL, e.g. 'webapp'."
  type        = string
  default     = "webapp"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]{0,62}$", var.db_name))
    error_message = "db_name must start with a letter and use only letters, numbers and underscores (max 63)."
  }
}

variable "master_username" {
  description = "Admin user name. The PASSWORD is never written anywhere - AWS creates it and keeps it in Secrets Manager."
  type        = string
  default     = "app_admin"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]{0,15}$", var.master_username))
    error_message = "master_username must start with a letter, use only letters, numbers and underscores, max 16 characters."
  }
}

variable "port" {
  description = "Port the database listens on (must match the DB security group)."
  type        = number
  default     = 5432
}

variable "kms_key_arn" {
  description = "Encryption key (from the kms module) for the database disk AND its password secret. null = AWS's own keys."
  type        = string
  default     = null
}

variable "multi_az" {
  description = "true = a hot standby copy in a second AZ that takes over automatically (prod). false = single copy (dev)."
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Days of automatic daily backups to keep (1-35). Also allows restore to any second in that window."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 35
    error_message = "backup_retention_days must be between 1 and 35."
  }
}

variable "deletion_protection" {
  description = "true = AWS refuses to delete the database (prod). Must be false to destroy."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "true = no last backup when the database is destroyed (dev). false = take one (prod)."
  type        = bool
  default     = false
}

variable "apply_immediately" {
  description = "true = apply setting changes now (dev). false = wait for the weekly maintenance window (prod, safer)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}