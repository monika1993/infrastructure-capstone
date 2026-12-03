# -----------------------------------------------------------------------------
# outputs.tf (module: backup)
# -----------------------------------------------------------------------------

output "vault_name" {
  description = "Name of the backup vault."
  value       = aws_backup_vault.this.name
}

output "plan_id" {
  description = "ID of the daily backup plan."
  value       = aws_backup_plan.this.id
}

output "role_arn" {
  description = "Role AWS Backup uses (needed for a manual 'backup now' job)."
  value       = aws_iam_role.this.arn
}