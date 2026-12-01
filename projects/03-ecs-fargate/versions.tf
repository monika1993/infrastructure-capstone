# -----------------------------------------------------------------------------
# versions.tf (root) - Project 3: ECS Fargate (production-style)
# Which Terraform version and which provider versions this project uses.
#
# Two providers:
#   aws    - builds everything in AWS
#   random - makes a secret value (Step 8: the header CloudFront sends to the
#            ALB, so the ALB only answers CloudFront).
# Both are declared now, so this file never changes again.
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.11.0" # 1.11+ is needed for S3 state locking without DynamoDB

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0" # any 6.x version, never 7.x
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6" # any 3.x from 3.6 up, never 4.x
    }
  }
}