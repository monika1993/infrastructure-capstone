# -----------------------------------------------------------------------------
# outputs.tf (module: github-oidc)
# The role ARNs go into GitHub (step 11) so the pipeline knows which badge
# to ask for.
# -----------------------------------------------------------------------------

output "oidc_provider_arn" {
  description = "ARN of the GitHub trust connection in this account."
  value       = local.provider_arn
}

output "plan_role_arn" {
  description = "Read-only role for pull requests. Put this in GitHub as AWS_PLAN_ROLE_ARN (step 11)."
  value       = aws_iam_role.plan.arn
}

output "apply_role_arn" {
  description = "Role for applying changes from GitHub Environments. Put this in GitHub as AWS_APPLY_ROLE_ARN (step 11)."
  value       = aws_iam_role.apply.arn
}

output "additional_role_arns" {
  description = "ARNs of any extra roles, by name."
  value       = { for k, r in aws_iam_role.additional : k => r.arn }
}