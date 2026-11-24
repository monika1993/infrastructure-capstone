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