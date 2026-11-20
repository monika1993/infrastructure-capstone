output "bucket_id" {
  description = "Bucket name (same as bucket_name input)"
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "Bucket ARN (use in IAM policies that reference this bucket)"
  value       = aws_s3_bucket.this.arn
}

output "bucket_regional_domain_name" {
  description = "Regional domain for API access (e.g. for CloudFront origin)"
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "bucket_domain_name" {
  description = "Global bucket domain (bucket.s3.amazonaws.com)"
  value       = aws_s3_bucket.this.bucket_domain_name
}