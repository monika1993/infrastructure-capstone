# -----------------------------------------------------------------------------
# providers.tf (root)
# Configures the AWS provider: which region to build in, and tags that are
# stamped on EVERY resource automatically.
#
# Credentials are NOT written here. Locally they come from your AWS CLI
# login. In GitHub Actions they come from the OIDC role.
#
# In Step 6 we add a second block here for "helm". It can only be set up once
# the cluster exists, because it needs the cluster's address to connect to.
# -----------------------------------------------------------------------------
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}