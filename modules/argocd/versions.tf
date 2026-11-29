# -----------------------------------------------------------------------------
# versions.tf (module: argocd)
# This module needs TWO providers:
#   aws  - to read the Git deploy key from SSM Parameter Store
#   helm - to install Argo CD and its applications into the cluster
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