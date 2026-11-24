# -----------------------------------------------------------------------------
# versions.tf (root) - Project 2: EKS + GitOps
# Which Terraform version and which provider versions this project uses.
#
# Two providers this time:
#   aws  - builds everything in AWS (network, cluster, roles ...)
#   helm - installs software INTO the cluster (add-ons, Argo CD).
#          Declared now so this file never changes again; it is first used
#          in Step 6, once the cluster exists.
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.11.0" # 1.11+ is needed for S3 state locking without DynamoDB

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0" # any 6.x version, never 7.x
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.2" # any 3.x from 3.2 up, never 4.x
    }
  }
}