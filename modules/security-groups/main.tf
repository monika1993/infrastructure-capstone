# -----------------------------------------------------------------------------
# main.tf (module: security-groups)
#
# Builds 3 firewalls ("security groups") - one guard per tier - and the rules
# between them. Each tier only accepts traffic from the tier directly above it:
#
#   Internet ──(80)──► [ALB guard] ──(app_port)──► [APP guard] ──(db_port)──► [DB guard]
#                                                       │
#                                                       └──(443)──► internet via NAT
#                                                                   (updates, AWS APIs)
#
# Anything not written here is BLOCKED. A security group with no rules = no traffic.
# Rules point at the OTHER guard (not at IP addresses), so when servers are
# replaced or scaled, the rules still work automatically.
# -----------------------------------------------------------------------------

locals {
  # Every (port, IP range) pair the load balancer accepts, e.g. "80_0.0.0.0/0".
  alb_cidr_rules = {
    for pair in setproduct(var.alb_ingress_ports, var.alb_ingress_cidr_blocks) :
    "${pair[0]}_${pair[1]}" => { port = pair[0], cidr = pair[1] }
  }

  # Every (port, prefix list) pair - only used in Project 3 (CloudFront only).
  alb_prefix_list_rules = {
    for pair in setproduct(var.alb_ingress_ports, var.alb_ingress_prefix_list_ids) :
    "${pair[0]}_${pair[1]}" => { port = pair[0], prefix_list_id = pair[1] }
  }
}

# -----------------------------------------------------------------------------
# The 3 guards (no rules inside - rules are separate resources below)
# Terraform removes AWS's default "allow all outgoing" rule, so each guard
# starts with NOTHING allowed.
# -----------------------------------------------------------------------------
resource "aws_security_group" "alb" {
  # checkov:skip=CKV2_AWS_5:False alarm: attached in the alb module (Checkov cannot see across modules)
  name        = "${var.name_prefix}-alb-sg"
  description = "Load balancer: accepts users from the internet, talks only to app servers"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-alb-sg", Tier = "public" })
}

resource "aws_security_group" "app" {
  # checkov:skip=CKV2_AWS_5:False alarm: attached to the EC2 servers / ECS tasks in other modules
  name        = "${var.name_prefix}-app-sg"
  description = "App servers: accept only the load balancer, talk to the database and HTTPS out"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-app-sg", Tier = "private" })
}

resource "aws_security_group" "db" {
  # checkov:skip=CKV2_AWS_5:False alarm: attached to the database in the rds module
  name        = "${var.name_prefix}-db-sg"
  description = "Database: accepts only the app servers, no outgoing traffic"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-db-sg", Tier = "database" })
}

# -----------------------------------------------------------------------------
# LOAD BALANCER rules
# -----------------------------------------------------------------------------

# IN: users on the allowed ports, from the allowed IP ranges.
resource "aws_vpc_security_group_ingress_rule" "alb_from_cidr" {
  for_each = local.alb_cidr_rules

  security_group_id = aws_security_group.alb.id
  description       = "Users to load balancer on port ${each.value.port}"
  ip_protocol       = "tcp"
  from_port         = each.value.port
  to_port           = each.value.port
  cidr_ipv4         = each.value.cidr
}

# IN (Project 3 only): users via an AWS-managed IP list, e.g. CloudFront.
resource "aws_vpc_security_group_ingress_rule" "alb_from_prefix_list" {
  for_each = local.alb_prefix_list_rules

  security_group_id = aws_security_group.alb.id
  description       = "Managed IP list to load balancer on port ${each.value.port}"
  ip_protocol       = "tcp"
  from_port         = each.value.port
  to_port           = each.value.port
  prefix_list_id    = each.value.prefix_list_id
}

# OUT: only to the app servers, on the app port (requests + health checks).
resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Load balancer to app servers"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.app.id
}

# -----------------------------------------------------------------------------
# APP SERVER rules
# -----------------------------------------------------------------------------

# IN: only from the load balancer guard. Nobody else can reach the servers.
resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  # checkov:skip=CKV_AWS_260:False alarm: source is the ALB security group, not 0.0.0.0/0
  security_group_id            = aws_security_group.app.id
  description                  = "Load balancer to app servers"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.alb.id
}

# OUT: HTTPS to the internet (through the NAT gateway) for updates,
# AWS services and Session Manager (our no-SSH login).
resource "aws_vpc_security_group_egress_rule" "app_https_out" {
  for_each = toset(var.app_egress_https_cidr_blocks)

  security_group_id = aws_security_group.app.id
  description       = "App servers HTTPS out (updates, AWS APIs, Session Manager)"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = each.value
}

# OUT: to the database guard, on the database port.
resource "aws_vpc_security_group_egress_rule" "app_to_db" {
  security_group_id            = aws_security_group.app.id
  description                  = "App servers to database"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.db.id
}

# -----------------------------------------------------------------------------
# DATABASE rules
# -----------------------------------------------------------------------------

# IN: only from the app server guard. No OUT rules at all.
resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.db.id
  description                  = "App servers to database"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.app.id
}