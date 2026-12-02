# -----------------------------------------------------------------------------
# outputs.tf (module: codedeploy)
# Values the app repo's pipeline needs to start a release.
# -----------------------------------------------------------------------------

output "app_name" {
  description = "CodeDeploy application name."
  value       = aws_codedeploy_app.this.name
}

output "deployment_group_name" {
  description = "CodeDeploy deployment group name."
  value       = aws_codedeploy_deployment_group.this.deployment_group_name
}

output "github_deploy_role_arn" {
  description = "Role the GitHub pipeline logs in with (null when no subjects were given)."
  value       = length(aws_iam_role.github_deploy) > 0 ? aws_iam_role.github_deploy[0].arn : null
}