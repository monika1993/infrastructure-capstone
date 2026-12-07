# -----------------------------------------------------------------------------
# main.tf (module: vpc)
#
# Builds the private network that everything else lives in:
#
#   Internet
#      |
#   Internet Gateway
#      |
#   PUBLIC subnets   (one per AZ)  -> only the load balancer + NAT gateways live here
#      |
#   NAT Gateway(s)   (outbound-only internet for private subnets)
#      |
#   PRIVATE subnets  (one per AZ)  -> web/app servers, containers
#      |
#   DATABASE subnets (one per AZ)  -> databases only, NO internet route at all
# -----------------------------------------------------------------------------

# Ask AWS which Availability Zones exist in the chosen region.
# The filter skips "Local Zones" that need opting in.
data "aws_availability_zones" "available" {
  # checkov:skip=CKV_AWS_394:We take only the first az_count zones; a new AZ does not change them
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  # Take the first N AZs, e.g. ["eu-west-2a", "eu-west-2b"]
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Work out subnet ranges automatically from the VPC range, so nobody has to
  # type subnet CIDRs by hand. cidrsubnet(vpc, newbits, number):
  #   cidrsubnet("10.10.0.0/16", 8, 0)  = "10.10.0.0/24"
  #   cidrsubnet("10.10.0.0/16", 8, 10) = "10.10.10.0/24"
  public_subnet_cidrs   = [for i in range(var.az_count) : cidrsubnet(var.vpc_cidr, var.subnet_newbits, i)]
  private_subnet_cidrs  = [for i in range(var.az_count) : cidrsubnet(var.vpc_cidr, var.subnet_newbits, i + 10)]
  database_subnet_cidrs = [for i in range(var.az_count) : cidrsubnet(var.vpc_cidr, var.subnet_newbits, i + 20)]

  # How many NAT gateways to create for the chosen mode.
  nat_gateway_count = (
    var.nat_gateway_mode == "none" ? 0 :
    var.nat_gateway_mode == "single" ? 1 :
    var.az_count
  )
}

# -----------------------------------------------------------------------------
# VPC - the private network itself
# -----------------------------------------------------------------------------
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true # needed for private DNS, RDS endpoints, VPC endpoints
  enable_dns_hostnames = true

  tags = merge(var.tags, { Name = "${var.name_prefix}-vpc" })

  lifecycle {
    # Stop early with a clear message if the region has fewer AZs than requested.
    precondition {
      condition     = length(data.aws_availability_zones.available.names) >= var.az_count
      error_message = "This region does not have enough Availability Zones for the requested az_count."
    }
  }
}

# Lock down the VPC's built-in "default" security group so nothing can
# accidentally use it. Having no rules here means: deny everything.
resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-default-sg-locked" })
}

# -----------------------------------------------------------------------------
# Internet Gateway - the door between the VPC and the internet
# -----------------------------------------------------------------------------
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-igw" })
}

# -----------------------------------------------------------------------------
# Subnets - one of each tier in every AZ.
# "count" creates N copies; count.index is 0, 1, 2 ...
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  count = var.az_count

  vpc_id            = aws_vpc.this.id
  cidr_block        = local.public_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  # Servers launched here do NOT get a public IP automatically.
  # The load balancer and NAT gateway get their own public addresses.
  map_public_ip_on_launch = false

  tags = merge(var.tags, var.public_subnet_tags, {
    Name = "${var.name_prefix}-public-${local.azs[count.index]}"
    Tier = "public"
  })
}

resource "aws_subnet" "private" {
  count = var.az_count

  vpc_id            = aws_vpc.this.id
  cidr_block        = local.private_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = merge(var.tags, var.private_subnet_tags, {
    Name = "${var.name_prefix}-private-${local.azs[count.index]}"
    Tier = "private"
  })
}

resource "aws_subnet" "database" {
  count = var.az_count

  vpc_id            = aws_vpc.this.id
  cidr_block        = local.database_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-database-${local.azs[count.index]}"
    Tier = "database"
  })
}

# -----------------------------------------------------------------------------
# NAT Gateways - let private servers start connections OUT to the internet
# (e.g. software updates), while nobody on the internet can connect IN.
# Each NAT gateway needs a fixed public IP (Elastic IP) and sits in a public subnet.
# -----------------------------------------------------------------------------
resource "aws_eip" "nat" {
  count = local.nat_gateway_count

  domain = "vpc"
  tags   = merge(var.tags, { Name = "${var.name_prefix}-nat-eip-${local.azs[count.index]}" })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  count = local.nat_gateway_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id

  tags = merge(var.tags, { Name = "${var.name_prefix}-nat-${local.azs[count.index]}" })

  depends_on = [aws_internet_gateway.this]
}

# -----------------------------------------------------------------------------
# Route tables - the "signposts" that tell traffic where to go.
# -----------------------------------------------------------------------------

# PUBLIC: one route table shared by all public subnets; internet traffic -> IGW.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-public-rt" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  count = var.az_count

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# PRIVATE: one route table per AZ, so each AZ can use its own NAT gateway.
# If one AZ fails, the other AZs keep their own internet path.
resource "aws_route_table" "private" {
  count = var.az_count

  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-private-rt-${local.azs[count.index]}" })
}

resource "aws_route" "private_nat" {
  # Only create this route if we actually have NAT gateways.
  count = local.nat_gateway_count > 0 ? var.az_count : 0

  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  # "single" mode -> everyone uses NAT 0. "per_az" mode -> each AZ uses its own NAT.
  nat_gateway_id = aws_nat_gateway.this[var.nat_gateway_mode == "single" ? 0 : count.index].id
}

resource "aws_route_table_association" "private" {
  count = var.az_count

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

# DATABASE: one route table with NO internet route. Databases can only talk
# inside the VPC. This is the "database stays private" requirement.
resource "aws_route_table" "database" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-database-rt" })
}

resource "aws_route_table_association" "database" {
  count = var.az_count

  subnet_id      = aws_subnet.database[count.index].id
  route_table_id = aws_route_table.database.id
}

# -----------------------------------------------------------------------------
# S3 Gateway Endpoint (free) - private subnets reach S3 over the AWS network
# instead of through the NAT gateway. Saves NAT data costs and is more private.
# -----------------------------------------------------------------------------
data "aws_region" "current" {}

resource "aws_vpc_endpoint" "s3" {
  count = var.enable_s3_gateway_endpoint ? 1 : 0

  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = aws_route_table.private[*].id

  tags = merge(var.tags, { Name = "${var.name_prefix}-s3-endpoint" })
}

# -----------------------------------------------------------------------------
# VPC Flow Logs - a record of network connections, kept in CloudWatch Logs.
# AWS needs an IAM role that allows the flow log service to write logs.
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "flow_logs" {
  # checkov:skip=CKV_AWS_158:CloudWatch Logs are encrypted by default with AWS-managed keys
  # checkov:skip=CKV_AWS_338:Short retention on purpose (cost); set by flow_logs_retention_days
  count = var.enable_flow_logs ? 1 : 0

  name              = "/aws/vpc/${var.name_prefix}/flow-logs"
  retention_in_days = var.flow_logs_retention_days
  tags              = var.tags
}

# "Who is allowed to use this role?" -> only the VPC Flow Logs service.
data "aws_iam_policy_document" "flow_logs_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  name               = "${var.name_prefix}-vpc-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.flow_logs_assume.json
  tags               = var.tags
}

# "What is this role allowed to do?" -> write into our one log group only.
data "aws_iam_policy_document" "flow_logs_write" {
  count = var.enable_flow_logs ? 1 : 0

  statement {
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogStreams",
    ]
    resources = [
      aws_cloudwatch_log_group.flow_logs[0].arn,
      "${aws_cloudwatch_log_group.flow_logs[0].arn}:*",
    ]
  }

  statement {
    actions   = ["logs:DescribeLogGroups"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  name   = "write-flow-logs"
  role   = aws_iam_role.flow_logs[0].id
  policy = data.aws_iam_policy_document.flow_logs_write[0].json
}

resource "aws_flow_log" "this" {
  count = var.enable_flow_logs ? 1 : 0

  vpc_id               = aws_vpc.this.id
  traffic_type         = "ALL" # accepted and rejected traffic
  log_destination_type = "cloud-watch-logs"
  log_destination      = aws_cloudwatch_log_group.flow_logs[0].arn
  iam_role_arn         = aws_iam_role.flow_logs[0].arn

  tags = merge(var.tags, { Name = "${var.name_prefix}-flow-log" })
}