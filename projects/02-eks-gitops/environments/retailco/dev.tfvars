# -----------------------------------------------------------------------------
# retailco / dev - Project 2 (EKS + GitOps)
# All the settings for this client's DEV environment.
# This file grows a little at each step.
# -----------------------------------------------------------------------------

# Who and where
client_name  = "retailco"
project_name = "eks"
environment  = "dev"
aws_region   = "eu-west-2"
owner        = "platform-team"

additional_tags = {
  CostCentre = "retailco-dev"
}

# Network - dev is small and cheap
vpc_cidr                 = "10.30.0.0/16" # Project 1 dev uses 10.10.0.0/16 - never overlap
az_count                 = 2
subnet_newbits           = 8        # /24 subnets, 251 IPs each - plenty for a 2-3 node cluster
nat_gateway_mode         = "single" # one NAT gateway - destroy when not practising
enable_flow_logs         = true
flow_logs_retention_days = 7

# Encryption - short safety window for dev, so a destroyed key is gone sooner
kms_deletion_window_days = 7

# Container images - destroy may delete stores with images in them (dev only)
ecr_repository_names = ["sample-app"]
ecr_force_delete     = true
ecr_max_image_count  = 10

# Kubernetes cluster - small and cheap for dev
kubernetes_version      = "1.37"                     # newest version in STANDARD support (check command in Step 5)
eks_log_types           = ["audit", "authenticator"] # who did what + who logged in
eks_log_retention_days  = 7
eks_node_instance_types = ["t3.medium"]
eks_node_capacity_type  = "ON_DEMAND"
eks_node_desired_size   = 2
eks_node_min_size       = 2
eks_node_max_size       = 3
eks_node_disk_size_gb   = 30

# Who may use kubectl on this cluster
eks_admin_principal_arns = [
  "arn:aws:iam::639267898581:role/retailco-github-apply", # the pipeline (apply role) - needs admin for Steps 6-7
  "arn:aws:iam::639267898581:user/devops-cli",            # you, from your laptop
]
eks_viewer_principal_arns = [
  "arn:aws:iam::639267898581:role/retailco-github-plan", # the pipeline (plan role) - read only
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

# GitOps - Argo CD deploys everything in gitops-apps/environments/dev
gitops_repo_url               = "git@github.com:retailco-org/gitops-apps.git"
gitops_repo_revision          = "main"
gitops_apps_path              = "environments/dev"
gitops_repo_ssh_key_parameter = "/retailco/eks/gitops-apps-deploy-key"