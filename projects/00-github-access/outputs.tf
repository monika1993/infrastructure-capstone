# -----------------------------------------------------------------------------
# outputs.tf (root: 00-github-access)
# Copy the two role ARNs into GitHub in step 11.
# -----------------------------------------------------------------------------

output "plan_role_arn" {
  description = "GitHub variable AWS_PLAN_ROLE_ARN (read-only, pull requests)."
  value       = module.github_oidc.plan_role_arn
}

output "apply_role_arn" {
  description = "GitHub variable AWS_APPLY_ROLE_ARN (changes, GitHub Environments only)."
  value       = module.github_oidc.apply_role_arn
}

output "oidc_provider_arn" {
  description = "The GitHub trust connection in this account."
  value       = module.github_oidc.oidc_provider_arn
}

output "additional_role_arns" {
  description = "Extra roles (Projects 2 and 3)."
  value       = module.github_oidc.additional_role_arns
}