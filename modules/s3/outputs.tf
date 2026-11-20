# -----------------------------------------------------------------------------
# outputs.tf (module: s3)
# Values this module hands back for other modules to use.
# e.g. the load balancer module needs bucket_id to know where to write logs.
# -----------------------------------------------------------------------------

output "bucket_id" {
  description = "Bucket name (S3 uses the name as its ID)."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "Bucket ARN - the full AWS address, used in permissions."
  value       = aws_s3_bucket.this.arn
}

output "bucket_domain_name" {
  description = "Bucket web address, e.g. name.s3.amazonaws.com."
  value       = aws_s3_bucket.this.bucket_domain_name
}

output "bucket_regional_domain_name" {
  description = "Bucket web address including the region (used later by CloudFront in Project 3)."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}