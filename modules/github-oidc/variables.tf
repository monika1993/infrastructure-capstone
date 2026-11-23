# -----------------------------------------------------------------------------
# variables.tf (module: github-oidc)
# The questions this module asks. One call = GitHub's login to ONE AWS account:
# the trust connection plus the "badges" (IAM roles) GitHub Actions may wear.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in role names, e.g. 'retailco-github' -> 'retailco-github-plan' and 'retailco-github-apply'."
  type        = string
}

variable "create_oidc_provider" {
  description = "true = create the GitHub trust connection in this account. false = it already exists (only one is allowed per account), so just use it."
  type        = bool
  default     = true
}

variable "github_repository" {
  description = "The ONLY GitHub repo allowed to use these roles, as 'owner/name', e.g. 'monikarajoriya/Infrastructure-Capstone'."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must look like 'owner/name', e.g. 'monikarajoriya/Infrastructure-Capstone'."
  }
}

variable "github_repository_subject" {
  description = <<-EOT
    Optional. How GitHub writes the repo inside its login ticket, if different
    from github_repository. Some organizations (e.g. new Enterprise ones) add ID
    numbers: "retailco-org@359824323/infrastructure-capstone@1460131910".
    null = use github_repository as it is.
  EOT
  type        = string
  default     = null

  validation {
    condition     = var.github_repository_subject == null || can(regex("^[A-Za-z0-9_.-]+(@[0-9]+)?/[A-Za-z0-9_.-]+(@[0-9]+)?$", var.github_repository_subject))
    error_message = "github_repository_subject must look like 'owner/name' or 'owner@123/name@456'."
  }
}

variable "plan_branches" {
  description = "Branches whose pipeline runs may use the read-only PLAN role (pull requests are always allowed)."
  type        = list(string)
  default     = ["main"]
}

variable "deployment_environments" {
  description = "GitHub Environments whose jobs may use the APPLY role, e.g. [\"dev\", \"prod\"]. Prod's approval rule is set in GitHub."
  type        = list(string)
  default     = ["dev", "prod"]

  validation {
    condition     = length(var.deployment_environments) > 0
    error_message = "deployment_environments needs at least one environment name."
  }
}

variable "state_bucket_name" {
  description = "Terraform state bucket. The plan role may read it and write the lock file (needed even for plan)."
  type        = string
}

variable "state_key_prefix" {
  description = "Folder inside the state bucket the plan role may use, e.g. 'retailco/' (covers every project of this client)."
  type        = string
}

variable "plan_role_policy_arns" {
  description = "AWS-managed permission sets for the PLAN role. ReadOnlyAccess = can look, cannot change."
  type        = list(string)
  default     = ["arn:aws:iam::aws:policy/ReadOnlyAccess"]
}

variable "apply_role_policy_arns" {
  description = "AWS-managed permission sets for the APPLY role. It creates VPCs, servers, databases and IAM roles, so it needs wide permissions."
  type        = list(string)
  default     = ["arn:aws:iam::aws:policy/AdministratorAccess"]
}

variable "additional_roles" {
  description = <<-EOT
    Extra badges for OTHER repos (Projects 2 and 3), e.g. an app repo that pushes
    images to ECR. Map of role name suffix -> settings:
      {
        ecr-push = {
          subjects    = ["repo:retailco/api:ref:refs/heads/main"]
          policy_arns = ["arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"]
        }
      }
  EOT
  type = map(object({
    subjects    = list(string)
    policy_arns = list(string)
  }))
  default = {}
}

variable "max_session_duration" {
  description = "Seconds a pipeline login lasts before it expires (3600 = 1 hour)."
  type        = number
  default     = 3600
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}