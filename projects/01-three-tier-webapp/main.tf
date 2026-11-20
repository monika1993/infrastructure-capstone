# -----------------------------------------------------------------------------
# main.tf (root) - Project 1: three-tier web app
#
# The root does not create resources directly. It calls modules (re-usable
# building blocks in ../../modules) and passes them values from variables.
#
# Build order for this project (we add one block at a time):
#   1. vpc        <- added now
#   2. s3         (next step)
#   3. ... (kms, alerts, security-groups, alb, ec2, rds, monitoring, github-oidc)
# -----------------------------------------------------------------------------

module "vpc" {
  source = "../../modules/vpc"

  name_prefix              = local.name_prefix
  vpc_cidr                 = var.vpc_cidr
  az_count                 = var.az_count
  nat_gateway_mode         = var.nat_gateway_mode
  enable_flow_logs         = var.enable_flow_logs
  flow_logs_retention_days = var.flow_logs_retention_days
}