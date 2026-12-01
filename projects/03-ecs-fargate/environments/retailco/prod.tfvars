# -----------------------------------------------------------------------------
# retailco / prod - Project 3 (ECS Fargate)
# All the settings for this client's PROD environment.
# Planned on every pull request; in this course it is never applied.
# This file grows a little at each step.
# -----------------------------------------------------------------------------

# Who and where
client_name  = "retailco"
project_name = "ecs"
environment  = "prod"
aws_region   = "eu-west-2"
owner        = "platform-team"

additional_tags = {
  CostCentre = "retailco-prod"
}

# Network - prod survives losing a whole AZ
vpc_cidr                 = "10.60.0.0/16" # P1 prod 10.20, P2 prod 10.40 - never overlap
az_count                 = 3
subnet_newbits           = 8        # /24 subnets, 251 IPs each
nat_gateway_mode         = "per_az" # one NAT gateway per AZ - no single point of failure
enable_flow_logs         = true
flow_logs_retention_days = 90