# -----------------------------------------------------------------------------
# retailco / prod - Project 2 (EKS + GitOps)
# Same code as dev, bigger and more resilient settings.
# This file grows a little at each step.
# -----------------------------------------------------------------------------

# Who and where
client_name  = "retailco"
project_name = "eks"
environment  = "prod"
aws_region   = "eu-west-2"
owner        = "platform-team"

additional_tags = {
  CostCentre = "retailco-prod"
}

# Network - 3 AZs, a NAT gateway in each, and bigger subnets because
# every pod takes an IP address from the subnet.
vpc_cidr                 = "10.40.0.0/16" # Project 1 prod uses 10.20.0.0/16 - never overlap
az_count                 = 3
subnet_newbits           = 6 # /22 subnets, 1019 IPs each
nat_gateway_mode         = "per_az"
enable_flow_logs         = true
flow_logs_retention_days = 90

# Encryption - longest safety window for prod (30 days to cancel a mistake)
kms_deletion_window_days = 30

# Container images - destroy is blocked while images exist (prod safety)
ecr_repository_names = ["sample-app"]
ecr_force_delete     = false
ecr_max_image_count  = 50

# Kubernetes cluster - bigger servers, more of them, all logs kept longer
kubernetes_version      = "1.37"
eks_log_types           = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
eks_log_retention_days  = 90
eks_node_instance_types = ["m6i.large"]
eks_node_capacity_type  = "ON_DEMAND"
eks_node_desired_size   = 3
eks_node_min_size       = 3
eks_node_max_size       = 6
eks_node_disk_size_gb   = 50

# Who may use kubectl on this cluster (same account as dev in this course;
# a real client would have a separate prod account with its own roles)
eks_admin_principal_arns = [
  "arn:aws:iam::639267898581:role/retailco-github-apply",
  "arn:aws:iam::639267898581:user/devops-cli",
]
eks_viewer_principal_arns = [
  "arn:aws:iam::639267898581:role/retailco-github-plan",
]

# App permissions (IRSA) - the load balancer controller gets its own role
enable_load_balancer_controller = true

# Cluster add-ons - installed and kept patched by AWS (newest version for 1.37)
eks_managed_addons = {
  "vpc-cni"        = {}
  "coredns"        = {}
  "kube-proxy"     = {}
  "metrics-server" = {}
}

# GitOps - Argo CD deploys everything in gitops-apps/environments/prod
gitops_repo_url               = "git@github.com:retailco-org/gitops-apps.git"
gitops_repo_revision          = "main"
gitops_apps_path              = "environments/prod"
gitops_repo_ssh_key_parameter = "/retailco/eks/gitops-apps-deploy-key"