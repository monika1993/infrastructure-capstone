# Look up which AZs exist in the chosen region (reads from AWS, doesn't create anything)
data "aws_availability_zones" "available" {
  state = "available"
}

# ─── VPC module ──────────────────────────────────────────
# One call creates the VPC, subnets, IGW, NAT, route tables
module "vpc" {
  source = "./modules/vpc" # path to the module's folder

  name_prefix = local.name_prefix # "infrastructure-capstone-dev" etc.
  vpc_cidr    = "10.0.0.0/16"

  # Take first 2 AZs from the available list (eu-west-1a, eu-west-1b)
  availability_zones = slice(data.aws_availability_zones.available.names, 0, 2)

  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.20.0/24"]

  # Cost vs HA: prod gets one NAT per AZ, lower envs share one
  single_nat_gateway = var.environment == "prod" ? false : true

  tags = local.tags # from locals.tf
}

# ─── Provider configuration ──────────────────────────────
provider "aws" {
  region = var.aws_region
}