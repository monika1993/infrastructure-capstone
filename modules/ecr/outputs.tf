# -----------------------------------------------------------------------------
# outputs.tf (module: ecr)
# Values this module hands back. The image address (URL) is what goes into
# the Kubernetes files in the gitops-apps repo.
# -----------------------------------------------------------------------------

output "repository_urls" {
  description = "App name -> image address, e.g. { sample-app = \"123456789012.dkr.ecr.eu-west-2.amazonaws.com/retailco-eks-dev/sample-app\" }."
  value       = { for k, r in aws_ecr_repository.this : k => r.repository_url }
}

output "repository_arns" {
  description = "App name -> full AWS address of the repository (for IAM policies)."
  value       = { for k, r in aws_ecr_repository.this : k => r.arn }
}

output "registry_id" {
  description = "The AWS account ID that owns the registry."
  value       = one(distinct([for r in aws_ecr_repository.this : r.registry_id]))
}