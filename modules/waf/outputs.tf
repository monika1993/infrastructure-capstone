# -----------------------------------------------------------------------------
# outputs.tf (module: waf)
# -----------------------------------------------------------------------------

output "web_acl_arn" {
  description = "ARN of the web firewall (CloudFront links to it with this)."
  value       = aws_wafv2_web_acl.this.arn
}

output "web_acl_name" {
  description = "Name of the web firewall."
  value       = aws_wafv2_web_acl.this.name
}

output "web_acl_id" {
  description = "ID of the web firewall (for CLI commands)."
  value       = aws_wafv2_web_acl.this.id
}