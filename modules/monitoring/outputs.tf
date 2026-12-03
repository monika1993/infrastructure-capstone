# -----------------------------------------------------------------------------
# outputs.tf (module: monitoring)
# Names of what was created - handy for testing alarms and finding the dashboard.
# -----------------------------------------------------------------------------

output "alarm_names" {
  description = "Names of all alarms created."
  value = concat(
    aws_cloudwatch_metric_alarm.alb_5xx[*].alarm_name,
    aws_cloudwatch_metric_alarm.target_5xx[*].alarm_name,
    aws_cloudwatch_metric_alarm.unhealthy_hosts[*].alarm_name,
    aws_cloudwatch_metric_alarm.no_healthy_hosts[*].alarm_name,
    aws_cloudwatch_metric_alarm.rds_free_storage[*].alarm_name,
    aws_cloudwatch_metric_alarm.rds_cpu[*].alarm_name,
    aws_cloudwatch_metric_alarm.ecs_cpu[*].alarm_name,
    aws_cloudwatch_metric_alarm.ecs_memory[*].alarm_name,
  )
}

output "release_rollback_alarm_names" {
  description = "Alarms that should stop a release and roll it back (Project 3, codedeploy module): the two website-error alarms."
  value = concat(
    aws_cloudwatch_metric_alarm.alb_5xx[*].alarm_name,
    aws_cloudwatch_metric_alarm.target_5xx[*].alarm_name,
  )
}

output "dashboard_name" {
  description = "Name of the CloudWatch dashboard (null if not created)."
  value       = length(aws_cloudwatch_dashboard.this) > 0 ? aws_cloudwatch_dashboard.this[0].dashboard_name : null
}