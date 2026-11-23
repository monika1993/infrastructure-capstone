# -----------------------------------------------------------------------------
# variables.tf (root: 00-github-access)
# Settings for GitHub's login to ONE AWS account.
# Values live in environments/<client>/<account>.tfvars.
# -----------------------------------------------------------------------------

variable "client_name" {
  description = "Short client name, lowercase, e.g. 'retailco'. Used in role names and the state folder the pipeline may use."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,14}$", var.client_name))
    error_message = "client_name must be 2-15 chars, lowercase letters, numbers or hyphens, starting with a letter."
  }
}

variable "aws_region" {
  description = "AWS region, e.g. 'eu-west-2'."
  type        = string
}

variable "owner" {
  description = "Team or person responsible, added as a tag."
  type        = string
}

variable "additional_tags" {
  description = "Any extra tags to put on every resource."
  type        = map(string)
  default     = {}
}

variable "github_repository" {
  description = "The ONLY GitHub repo allowed to log in, as 'owner/name'."
  type        = string
}

variable "github_repository_subject" {
  description = "Optional: the repo as GitHub writes it in the login ticket, if it includes ID numbers (owner@id/name@id). null = same as github_repository."
  type        = string
  default     = null
}

variable "create_oidc_provider" {
  description = "true = create the GitHub trust connection. false = this AWS account already has one (only one is allowed per account)."
  type        = bool
  default     = true
}

variable "deployment_environments" {
  description = "GitHub Environments allowed to use the APPLY role, e.g. [\"dev\", \"prod\"]."
  type        = list(string)
  default     = ["dev", "prod"]
}

variable "state_bucket_name" {
  description = "Terraform state bucket in this account (printed by scripts/bootstrap-state-bucket.sh)."
  type        = string
}

variable "apply_role_policy_arns" {
  description = "Permission sets for the APPLY role."
  type        = list(string)
  default     = ["arn:aws:iam::aws:policy/AdministratorAccess"]
}

variable "additional_roles" {
  description = "Extra roles for other repos (Projects 2 and 3). Empty for now."
  type = map(object({
    subjects    = list(string)
    policy_arns = list(string)
  }))
  default = {}
}