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

# -----------------------------------------------------------------------------
# Step 5: the Kubernetes cluster and its worker nodes.
# - control plane and nodes in the PRIVATE subnets
# - Kubernetes secrets and control plane logs locked with the client's key
# - who may use kubectl is listed in tfvars (admins and viewers)
# -----------------------------------------------------------------------------
module "eks" {
  source = "../../modules/eks"

  cluster_name       = local.cluster_name
  kubernetes_version = var.kubernetes_version
  subnet_ids         = module.vpc.private_subnet_ids

  endpoint_public_access = var.eks_endpoint_public_access
  public_access_cidrs    = var.eks_public_access_cidrs
  enabled_log_types      = var.eks_log_types
  log_retention_days     = var.eks_log_retention_days

  enable_secrets_encryption = true
  kms_key_arn               = module.kms.key_arn

  node_instance_types = var.eks_node_instance_types
  node_capacity_type  = var.eks_node_capacity_type
  node_desired_size   = var.eks_node_desired_size
  node_min_size       = var.eks_node_min_size
  node_max_size       = var.eks_node_max_size
  node_disk_size_gb   = var.eks_node_disk_size_gb

  admin_principal_arns  = var.eks_admin_principal_arns
  viewer_principal_arns = var.eks_viewer_principal_arns
}
# -----------------------------------------------------------------------------
# Step 6: IRSA - an AWS badge for ONE app inside the cluster.
# The AWS Load Balancer Controller (installed in Step 7) creates load
# balancers for our apps, so it needs ELB/EC2 permissions. Only its own
# service account "kube-system:aws-load-balancer-controller" may use them.
# -----------------------------------------------------------------------------
module "irsa_load_balancer_controller" {
  source = "../../modules/irsa"
  count  = var.enable_load_balancer_controller ? 1 : 0

  role_name         = "${local.name_prefix}-aws-load-balancer-controller"
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_issuer       = module.eks.oidc_issuer
  service_accounts  = ["kube-system:aws-load-balancer-controller"]

  attach_load_balancer_controller_policy = true
}

# -----------------------------------------------------------------------------
# Step 7: cluster add-ons.
# - EKS managed add-ons (AWS keeps them patched)
# - AWS Load Balancer Controller (Helm), using its IRSA role from Step 6
# depends_on: wait until the cluster, its nodes AND the whole network are
# ready - and at destroy time, remove these BEFORE the network (NAT gateway,
# subnets), so the controller can still reach AWS to delete app load balancers.
# -----------------------------------------------------------------------------
module "eks_addons" {
  source = "../../modules/eks-addons"

  cluster_name       = module.eks.cluster_name
  kubernetes_version = module.eks.cluster_version
  region             = var.aws_region
  vpc_id             = module.vpc.vpc_id

  managed_addons = var.eks_managed_addons

  enable_load_balancer_controller   = var.enable_load_balancer_controller
  load_balancer_controller_role_arn = var.enable_load_balancer_controller ? module.irsa_load_balancer_controller[0].role_arn : null

  depends_on = [module.eks, module.vpc]
}

# -----------------------------------------------------------------------------
# Step 8: GitOps with Argo CD.
# Argo CD keeps the cluster the same as <gitops_apps_path> in the gitops-apps
# repo. depends_on: install it AFTER the add-ons (load balancer controller)
# and the network, so at destroy time it is removed FIRST - while the load
# balancer controller and the NAT gateway still work - and its apps' load
# balancers are cleaned up properly.
# -----------------------------------------------------------------------------
module "argocd" {
  source = "../../modules/argocd"

  cluster_name = module.eks.cluster_name
  region       = var.aws_region

  repo_url               = var.gitops_repo_url
  repo_ssh_key_parameter = var.gitops_repo_ssh_key_parameter
  target_revision        = var.gitops_repo_revision
  apps_path              = var.gitops_apps_path

  depends_on = [module.eks_addons, module.vpc]
}