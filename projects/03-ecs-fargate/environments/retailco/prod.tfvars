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


# Encryption - 30 days to change your mind after a destroy
kms_deletion_window_days = 30

# Alerts - who gets the emails (in real life: the team's shared address)
alert_email_addresses = ["monika.rajoriya13@gmail.com", "shashanksen28@gmail.com"]


# Container images - never delete a store that still has images
ecr_repository_names = ["web"]
ecr_force_delete     = false
ecr_max_image_count  = 50