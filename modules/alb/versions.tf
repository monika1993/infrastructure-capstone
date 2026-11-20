# -----------------------------------------------------------------------------
# versions.tf (module)
# Tells Terraform which provider this module needs. The module does NOT set the
# region or credentials - the root (the project folder) does that.
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }
}
