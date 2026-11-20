# -----------------------------------------------------------------------------
# outputs.tf (module: security-groups)
# The IDs of the 3 guards. Later modules attach them:
#   load balancer (step 6) -> alb_security_group_id
#   app servers   (step 7) -> app_security_group_id
#   database      (step 8) -> db_security_group_id
# -----------------------------------------------------------------------------

output "alb_security_group_id" {
  description = "Security group for the load balancer."
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "Security group for the app servers."
  value       = aws_security_group.app.id
}

output "db_security_group_id" {
  description = "Security group for the database."
  value       = aws_security_group.db.id
}