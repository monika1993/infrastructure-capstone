# -----------------------------------------------------------------------------
# outputs.tf (module: alerts)
# Values this module hands back. The monitoring module (step 9) uses topic_arn
# to say "when this alarm fires, send it HERE".
# -----------------------------------------------------------------------------

output "topic_arn" {
  description = "Full AWS address of the alert topic. Alarms send to this."
  value       = aws_sns_topic.this.arn
}

output "topic_name" {
  description = "Name of the alert topic."
  value       = aws_sns_topic.this.name
}

output "subscribed_emails" {
  description = "Email addresses subscribed to the topic (each must confirm)."
  value       = var.email_addresses
}