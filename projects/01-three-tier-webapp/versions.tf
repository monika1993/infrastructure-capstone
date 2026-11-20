# -----------------------------------------------------------------------------
# versions.tf (root)
# Which Terraform version and which provider versions this project uses.
# The exact provider version chosen gets recorded in .terraform.lock.hcl
# (commit that file to Git so everyone uses the same version).
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.11.0" # 1.11+ is needed for S3 state locking without DynamoDB

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0" # any 6.x version, never 7.x (which might break things)
    }
  }
}