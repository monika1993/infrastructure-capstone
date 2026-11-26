# -----------------------------------------------------------------------------
# outputs.tf (module: irsa)
# The role ARN goes onto the Kubernetes service account as the annotation
# eks.amazonaws.com/role-arn (done by the Helm chart in Step 7).
# -----------------------------------------------------------------------------

output "role_arn" {
  description = "ARN of the IRSA role (put on the service account annotation)."
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Name of the IRSA role."
  value       = aws_iam_role.this.name
}