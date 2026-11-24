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