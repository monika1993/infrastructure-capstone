# -----------------------------------------------------------------------------
# providers.tf (root)
# Configures the AWS provider: which region to build in, and tags that are
# stamped on EVERY resource automatically (great for cost reports per client).
#
# Credentials are NOT written here. Locally they come from your AWS CLI
# profile (aws configure / aws sso login). In GitHub Actions they will come
# from a short-lived OIDC role.
# -----------------------------------------------------------------------------
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}