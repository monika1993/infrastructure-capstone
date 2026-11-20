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

# -----------------------------------------------------------------------------
# Step 2: S3 bucket for logs (the load balancer will write its access logs
# here in step 6). The same s3 module can be called again with a different
# name and bucket_purpose whenever we need another bucket.
# -----------------------------------------------------------------------------
module "logs_bucket" {
  source = "../../modules/s3"

  name_prefix               = local.name_prefix
  bucket_purpose            = "logs"
  force_destroy             = var.logs_bucket_force_destroy
  expire_objects_after_days = var.logs_bucket_expire_days
  allow_alb_log_delivery    = true
  # kms_key_arn stays empty on purpose: load balancer logs only support
  # S3's own encryption (SSE-S3).
}