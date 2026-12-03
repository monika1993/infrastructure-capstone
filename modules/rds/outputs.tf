# -----------------------------------------------------------------------------
# outputs.tf (module: rds)
# Values this module hands back:
#   app servers (step 7 module) -> address, port, read_secret_policy_json
#   monitoring  (step 9)        -> db_instance_identifier (low disk alarm)
# -----------------------------------------------------------------------------

output "db_instance_identifier" {
  description = "Database name in AWS, e.g. retailco-webapp-dev-db (CloudWatch alarms use this)."
  value       = aws_db_instance.this.identifier
}
output "db_instance_arn" {
  description = "ARN of the database (the backup module selects it with this)."
  value       = aws_db_instance.this.arn
}

output "address" {
  description = "Database hostname the app connects to (private, inside the VPC only)."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Database port."
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Name of the database inside PostgreSQL."
  value       = aws_db_instance.this.db_name
}

output "master_username" {
  description = "Admin user name (the password is in Secrets Manager, never here)."
  value       = aws_db_instance.this.username
}

output "master_user_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the admin password."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}

output "read_secret_policy_json" {
  description = "Ready-made permission that lets a role read the password secret."
  value       = data.aws_iam_policy_document.read_secret.json
}