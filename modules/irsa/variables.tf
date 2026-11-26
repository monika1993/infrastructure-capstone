# -----------------------------------------------------------------------------
# variables.tf (module: irsa)
# The questions this module asks. One call of this module = one IAM role
# for one app (one or a few Kubernetes service accounts).
# -----------------------------------------------------------------------------

variable "role_name" {
  description = "Name of the IAM role, e.g. 'retailco-eks-dev-aws-load-balancer-controller'."
  type        = string

  validation {
    condition     = length(var.role_name) <= 57
    error_message = "role_name must be 57 characters or less (the preset policy adds '-policy')."
  }
}

variable "oidc_provider_arn" {
  description = "ARN of the cluster's OIDC provider (eks module output oidc_provider_arn)."
  type        = string
}

variable "oidc_issuer" {
  description = "The cluster's token issuer WITHOUT https:// (eks module output oidc_issuer)."
  type        = string
}

variable "service_accounts" {
  description = "Which Kubernetes service accounts may use this role, as \"namespace:name\", e.g. [\"kube-system:aws-load-balancer-controller\"]."
  type        = list(string)

  validation {
    condition     = length(var.service_accounts) > 0 && alltrue([for sa in var.service_accounts : can(regex("^[a-z0-9-]+:[a-z0-9-]+$", sa))])
    error_message = "service_accounts: at least one, each written as namespace:name (lowercase, numbers, hyphens)."
  }
}

variable "policy_arns" {
  description = "AWS ready-made (managed) policies to attach, e.g. [\"arn:aws:iam::aws:policy/AmazonEBSCSIDriverPolicy\"]."
  type        = list(string)
  default     = []
}

variable "inline_policies" {
  description = "Small custom policies: name -> policy JSON."
  type        = map(string)
  default     = {}
}

variable "attach_load_balancer_controller_policy" {
  description = "Preset: create and attach the official AWS Load Balancer Controller permissions."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}