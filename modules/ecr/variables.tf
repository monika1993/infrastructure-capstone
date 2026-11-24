# -----------------------------------------------------------------------------
# variables.tf (module: ecr)
# The questions this module asks. One call of this module = one or more
# image stores (repositories) with the same settings.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix for the repository names, e.g. 'retailco-eks-dev' -> 'retailco-eks-dev/sample-app'."
  type        = string
}

variable "repository_names" {
  description = "One repository per app image, e.g. [\"sample-app\", \"api\"]. Lowercase letters, numbers, - _ . only."
  type        = list(string)

  validation {
    condition     = alltrue([for n in var.repository_names : can(regex("^[a-z0-9]+([._-][a-z0-9]+)*$", n))])
    error_message = "repository_names: lowercase letters, numbers, and - _ . between them (e.g. sample-app)."
  }
}

variable "image_tag_mutability" {
  description = "IMMUTABLE = a tag (e.g. v1.2 or a git commit id) can never be overwritten. Safer for GitOps: what Git says is exactly what runs."
  type        = string
  default     = "IMMUTABLE"

  validation {
    condition     = contains(["MUTABLE", "IMMUTABLE"], var.image_tag_mutability)
    error_message = "image_tag_mutability must be MUTABLE or IMMUTABLE."
  }
}

variable "scan_on_push" {
  description = "Check every new image for known security holes (CVEs) as soon as it is pushed."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "Our own KMS key to encrypt the images. null = AWS's own encryption (AES-256)."
  type        = string
  default     = null
}

variable "force_delete" {
  description = "true = destroy deletes the repository even if it still has images (dev). false = destroy fails while images exist (prod safety)."
  type        = bool
  default     = false
}

variable "max_image_count" {
  description = "Keep only the newest N images per repository; older ones are deleted automatically (saves storage cost)."
  type        = number
  default     = 30

  validation {
    condition     = var.max_image_count >= 1
    error_message = "max_image_count must be at least 1."
  }
}

variable "untagged_image_expiry_days" {
  description = "Delete images with no tag after N days (leftovers from re-builds)."
  type        = number
  default     = 7

  validation {
    condition     = var.untagged_image_expiry_days >= 1
    error_message = "untagged_image_expiry_days must be at least 1."
  }
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}