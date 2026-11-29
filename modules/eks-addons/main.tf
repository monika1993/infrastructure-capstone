# -----------------------------------------------------------------------------
# main.tf (module: eks-addons)
#
# Installs the cluster "essentials":
#
#   EKS managed add-ons ........ installed and updated by AWS:
#     vpc-cni ........ gives every pod an IP address from our VPC
#     coredns ........ the cluster's phone book (service name -> IP)
#     kube-proxy ..... routes traffic to the right pods on each node
#     metrics-server . CPU/memory numbers (kubectl top, autoscaling)
#   (EKS installed the first three by itself in Step 5; here we take them
#    over as MANAGED add-ons, so AWS keeps them patched and Terraform
#    records their versions.)
#
#   AWS Load Balancer Controller (Helm chart) ... watches Kubernetes
#     Ingress / Service objects and creates real AWS load balancers for them.
#     Runs with its own IRSA role (Step 6).
# -----------------------------------------------------------------------------

# Newest add-on version for this Kubernetes version (only for add-ons where
# tfvars did not pin a version).
data "aws_eks_addon_version" "this" {
  for_each = { for name, cfg in var.managed_addons : name => cfg if cfg.version == null }

  addon_name         = each.key
  kubernetes_version = var.kubernetes_version
  most_recent        = true
}

resource "aws_eks_addon" "this" {
  for_each = var.managed_addons

  cluster_name  = var.cluster_name
  addon_name    = each.key
  addon_version = each.value.version != null ? each.value.version : data.aws_eks_addon_version.this[each.key].version

  configuration_values     = each.value.configuration_values
  service_account_role_arn = each.value.service_account_role_arn

  # EKS already installed vpc-cni, coredns and kube-proxy by itself.
  # OVERWRITE = "take them over and use our settings".
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = var.tags
}

# -----------------------------------------------------------------------------
# AWS Load Balancer Controller.
# Chart: https://aws.github.io/eks-charts  (aws-load-balancer-controller)
# - its service account carries the IRSA role from Step 6
# - region and VPC are given directly (pods cannot read them from the node)
# - the "service mutator webhook" is OFF: with it on, creating ANY Service in
#   the cluster fails while the controller is not running (e.g. during
#   rebuilds). We always say explicitly when we want an AWS load balancer.
# -----------------------------------------------------------------------------
resource "helm_release" "load_balancer_controller" {
  count = var.enable_load_balancer_controller ? 1 : 0

  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = var.load_balancer_controller_chart_version
  namespace  = "kube-system"

  wait        = true # only "done" when the controller pods are running
  atomic      = true # if the install fails, remove it again (clean retry)
  timeout     = 600  # seconds
  max_history = 5    # keep the last 5 versions for "helm rollback"

  values = [yamlencode({
    clusterName  = var.cluster_name
    region       = var.region
    vpcId        = var.vpc_id
    replicaCount = 2 # two copies, on different nodes if possible

    serviceAccount = {
      create = true
      name   = "aws-load-balancer-controller"
      annotations = {
        "eks.amazonaws.com/role-arn" = var.load_balancer_controller_role_arn
      }
    }

    enableServiceMutatorWebhook = false
  })]

  # Networking (vpc-cni) and DNS (coredns) must be in place first.
  depends_on = [aws_eks_addon.this]
}