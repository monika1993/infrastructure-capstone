# -----------------------------------------------------------------------------
# providers.tf (root: 00-github-access)
# Which AWS region to use, and tags stamped on every resource.
# Credentials come from your AWS CLI login (aws configure / AWS_PROFILE).
# Log in to the account you want the GitHub login created in.
# -----------------------------------------------------------------------------
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}