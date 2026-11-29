# -----------------------------------------------------------------------------
# versions.tf (module: eks-addons)
# This module needs TWO providers:
#   aws  - for the EKS managed add-ons
#   helm - to install the AWS Load Balancer Controller chart into the cluster
# The root configures both (region, credentials, which cluster to talk to).
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = ">= 3.2, < 4.0"
    }
  }
}