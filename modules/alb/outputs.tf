# -----------------------------------------------------------------------------
# outputs.tf (module: alb)
# Values this module hands back:
#   app servers (step 7) -> blue_target_group_arn (join this list of servers)
#   monitoring  (step 9) -> the *_arn_suffix values (CloudWatch uses these)
#   you                  -> dns_name (the website address to open)
# -----------------------------------------------------------------------------

output "alb_arn" {
  description = "Full AWS address of the load balancer."
  value       = aws_lb.this.arn
}

output "alb_arn_suffix" {
  description = "Short form of the ARN that CloudWatch alarms use (step 9)."
  value       = aws_lb.this.arn_suffix
}

output "dns_name" {
  description = "Web address of the load balancer - open http://<this> in a browser."
  value       = aws_lb.this.dns_name
}

output "zone_id" {
  description = "Hosted zone of the load balancer (for a domain name record later)."
  value       = aws_lb.this.zone_id
}

output "blue_target_group_arn" {
  description = "Target group the app servers join (step 7)."
  value       = aws_lb_target_group.blue.arn
}

output "blue_target_group_arn_suffix" {
  description = "Short form used by CloudWatch alarms for unhealthy servers (step 9)."
  value       = aws_lb_target_group.blue.arn_suffix
}

output "blue_target_group_name" {
  description = "Name of the blue target group."
  value       = aws_lb_target_group.blue.name
}

output "green_target_group_arn" {
  description = "Green target group (Project 3 only), otherwise null."
  value       = var.create_green_target_group ? aws_lb_target_group.green[0].arn : null
}

output "green_target_group_name" {
  description = "Name of the green target group (Project 3 only), otherwise null."
  value       = var.create_green_target_group ? aws_lb_target_group.green[0].name : null
}

output "http_listener_arn" {
  description = "Port 80 listener (the blue/green one in Project 3). CodeDeploy needs it."
  value       = var.create_green_target_group ? aws_lb_listener.http_blue_green[0].arn : aws_lb_listener.http[0].arn
}

output "https_listener_arn" {
  description = "Port 443 listener, or null when there is no certificate."
  value       = local.https_enabled ? aws_lb_listener.https[0].arn : null
}

output "test_listener_arn" {
  description = "Test listener (Project 3 only), otherwise null."
  value       = length(aws_lb_listener.test) > 0 ? aws_lb_listener.test[0].arn : null
}