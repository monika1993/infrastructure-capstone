# -----------------------------------------------------------------------------
# outputs.tf (module: irsa)
# The role ARN goes onto the Kubernetes service account as the annotation
# eks.amazonaws.com/role-arn (done by the Helm chart in Step 7).
#
# depends_on on role_arn: the ARN only counts as "ready" once the role's
# PERMISSIONS are attached. So whatever uses this role (e.g. the load balancer
# controller) is installed AFTER the permissions exist, and at destroy time it
# is removed BEFORE the permissions are taken away. Without this, Terraform
# removed the permissions first and the controller could not finish deleting
# its load balancer resources.
# -----------------------------------------------------------------------------

output "role_arn" {
  description = "ARN of the IRSA role (put on the service account annotation)."
  value       = aws_iam_role.this.arn

  depends_on = [
    aws_iam_role_policy_attachment.managed,
    aws_iam_role_policy.inline,
    aws_iam_role_policy_attachment.load_balancer_controller,
  ]
}

output "role_name" {
  description = "Name of the IRSA role."
  value       = aws_iam_role.this.name
}