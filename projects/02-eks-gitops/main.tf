# -----------------------------------------------------------------------------
# main.tf (root) - Project 2: EKS + GitOps
#
# The root does not create resources directly. It calls modules (re-usable
# building blocks in ../../modules) and passes them values from variables.
#
# Build order for this project (we add one block at a time):
#   1. vpc         <- added now (same module as Project 1, plus Kubernetes tags)
#   2. kms         (encryption key for cluster secrets)
#   3. ecr         (container image store)
#   4. eks         (the cluster and its nodes)
#   5. irsa        (AWS permissions for individual Kubernetes apps)
#   6. eks-addons  (cluster essentials + load balancer controller)
#   7. argocd      (GitOps: deploys the apps from the gitops-apps repo)
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# Step 1: the network.
# Same vpc module as Project 1. The only new thing is two subnet tags.
# They are fixed Kubernetes rules (the same for every client), so they are
# written here and not in tfvars:
#   public subnets  "kubernetes.io/role/elb"          = "1"
#       -> "internet-facing load balancers for Kubernetes go HERE"
#   private subnets "kubernetes.io/role/internal-elb" = "1"
#       -> "internal load balancers for Kubernetes go HERE"
# The AWS Load Balancer Controller (Step 6) reads these tags to pick subnets.
# Database subnets are still created by the module. Project 2 does not use
# them; they are free and left alone.
# -----------------------------------------------------------------------------
module "vpc" {
  source = "../../modules/vpc"

  name_prefix              = local.name_prefix
  vpc_cidr                 = var.vpc_cidr
  az_count                 = var.az_count
  subnet_newbits           = var.subnet_newbits
  nat_gateway_mode         = var.nat_gateway_mode
  enable_flow_logs         = var.enable_flow_logs
  flow_logs_retention_days = var.flow_logs_retention_days

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# -----------------------------------------------------------------------------
# Step 3: the client's own encryption key.
# Same kms module as Project 1. Used from Step 5 for:
#   - Kubernetes secrets (EKS "envelope encryption")
#   - the cluster's log group
# No alert topic in this project, so no extra AWS services are listed.
# -----------------------------------------------------------------------------
module "kms" {
  source = "../../modules/kms"

  name_prefix             = local.name_prefix
  description             = "Encryption key for ${local.name_prefix}: Kubernetes secrets and cluster logs"
  deletion_window_in_days = var.kms_deletion_window_days
}

# -----------------------------------------------------------------------------
# Step 4: private image stores (one per app).
# Images are encrypted with the client's key from Step 3.
# Tags can never be overwritten (IMMUTABLE - the module default), so the
# image version written in Git is exactly what runs in the cluster.
# -----------------------------------------------------------------------------
module "ecr" {
  source = "../../modules/ecr"

  name_prefix      = local.name_prefix
  repository_names = var.ecr_repository_names
  kms_key_arn      = module.kms.key_arn
  force_delete     = var.ecr_force_delete
  max_image_count  = var.ecr_max_image_count
}