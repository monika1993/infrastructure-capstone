# -----------------------------------------------------------------------------
# outputs.tf (module: cloudfront)
# -----------------------------------------------------------------------------

output "domain_name" {
  description = "The site's address, e.g. d1234abcd.cloudfront.net (open https://<this>)."
  value       = aws_cloudfront_distribution.this.domain_name
}

output "distribution_id" {
  description = "ID of the distribution (for CLI commands and the console)."
  value       = aws_cloudfront_distribution.this.id
}

output "distribution_arn" {
  description = "ARN of the distribution."
  value       = aws_cloudfront_distribution.this.arn
}

output "origin_verify_header_name" {
  description = "Name of the secret header sent to the load balancer."
  value       = var.origin_verify_header_name
}

output "origin_verify_header_value" {
  description = "Value of the secret header (the load balancer's firewall checks it)."
  value       = random_password.origin_verify.result
  sensitive   = true
}