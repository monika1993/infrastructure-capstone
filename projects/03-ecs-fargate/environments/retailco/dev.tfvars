# -----------------------------------------------------------------------------
# retailco / dev - Project 3 (ECS Fargate)
# All the settings for this client's DEV environment.
# This file grows a little at each step.
# -----------------------------------------------------------------------------

# Who and where
client_name  = "retailco"
project_name = "ecs"
environment  = "dev"
aws_region   = "eu-west-2"
owner        = "platform-team"

additional_tags = {
  CostCentre = "retailco-dev"
}

# Network - dev is small and cheap
vpc_cidr                 = "10.50.0.0/16" # P1 dev 10.10, P2 dev 10.30 - never overlap
az_count                 = 2
subnet_newbits           = 8        # /24 subnets, 251 IPs each
nat_gateway_mode         = "single" # one NAT gateway - destroy when not practising
enable_flow_logs         = true
flow_logs_retention_days = 7