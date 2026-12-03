# -----------------------------------------------------------------------------
# versions.tf (module)
# Tells Terraform which providers this module needs. The module does NOT set the
# region or credentials - the root (the project folder) does that.
#   aws    - the CloudFront distribution
#   random - the secret header value CloudFront sends to the load balancer
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.6, < 4.0"
    }
  }
}