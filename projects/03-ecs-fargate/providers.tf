# -----------------------------------------------------------------------------
# providers.tf (root)
# Configures the AWS provider: which region to build in, and tags that are
# stamped on EVERY resource automatically.
#
# Credentials are NOT written here. Locally they come from your AWS CLI
# login. In GitHub Actions they come from the OIDC role.
#
# There are TWO aws blocks:
#   1. the normal one (London, var.aws_region) - almost everything
#   2. "us_east_1" (Virginia) - AWS only accepts a WAF for CloudFront in
#      us-east-1. First used in Step 8. Declared now so this file never
#      changes again. An unused provider block costs nothing.
# -----------------------------------------------------------------------------
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = local.common_tags
  }
}