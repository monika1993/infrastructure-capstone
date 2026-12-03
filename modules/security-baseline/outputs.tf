# -----------------------------------------------------------------------------
# outputs.tf (module: security-baseline)
# -----------------------------------------------------------------------------

output "cloudtrail_name" {
  description = "Name of the CloudTrail trail."
  value       = aws_cloudtrail.this.name
}

output "guardduty_detector_id" {
  description = "ID of the GuardDuty detector (for CLI commands, e.g. sample findings)."
  value       = aws_guardduty_detector.this.id
}

output "findings_rule_name" {
  description = "EventBridge rule that emails GuardDuty findings."
  value       = aws_cloudwatch_event_rule.guardduty_findings.name
}