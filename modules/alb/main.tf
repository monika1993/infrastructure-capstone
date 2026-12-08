# -----------------------------------------------------------------------------
# main.tf (module: alb)
#
# Builds the front door of the website:
#
#   Users ──► Listener (port 80) ──► Load balancer ──► Target group ──► healthy servers
#                                         │
#                                         └──► access logs ──► S3 logs bucket
#
#   Load balancer .. sits in the PUBLIC subnets, spread over 2+ AZs
#   Listener ....... "on port 80, do THIS" (forward to servers, or redirect to HTTPS)
#   Target group ... the list of servers + the health check that decides who
#                    is healthy enough to receive users
# -----------------------------------------------------------------------------

locals {
  # AWS allows only 32 characters for load balancer and target group names,
  # so the prefix is shortened to 24 characters (and a trailing "-" removed).
  short_prefix = trimsuffix(substr(var.name_prefix, 0, 24), "-")

  https_enabled = var.certificate_arn != null
}

# -----------------------------------------------------------------------------
# The load balancer
# -----------------------------------------------------------------------------
resource "aws_lb" "this" {
  # checkov:skip=CKV_AWS_150:Dev must be destroyable; prod.tfvars sets alb_deletion_protection = true
  # checkov:skip=CKV2_AWS_20:Practice project, no own domain so no certificate; HTTPS is done by CloudFront in Project 3
  # checkov:skip=CKV2_AWS_28:Project 3 attaches a WAF in the waf module; Project 1 is a no-WAF learning project
  name               = "${local.short_prefix}-alb"
  load_balancer_type = "application"
  internal           = var.internal
  subnets            = var.subnet_ids
  security_groups    = var.security_group_ids

  drop_invalid_header_fields = true # reject malformed requests (security best practice)
  enable_deletion_protection = var.enable_deletion_protection
  idle_timeout               = var.idle_timeout

  # Write a line for every request into the S3 logs bucket (only if a bucket
  # is given). No prefix, so files land in AWSLogs/<account>/... which is
  # exactly the folder the s3 module's bucket policy allows.
  dynamic "access_logs" {
    for_each = var.access_logs_bucket == null ? [] : [1]
    content {
      bucket  = var.access_logs_bucket
      enabled = true
    }
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-alb" })
}

# -----------------------------------------------------------------------------
# Target groups - the list of servers, and how to check they are healthy.
# "blue" is the normal one. "green" only exists for Project 3 releases.
# -----------------------------------------------------------------------------
resource "aws_lb_target_group" "blue" {
  # checkov:skip=CKV_AWS_378:ALB to app traffic stays inside our private VPC; HTTPS ends at the ALB/CloudFront
  name                 = "${local.short_prefix}-blue"
  port                 = var.target_port
  protocol             = "HTTP"
  vpc_id               = var.vpc_id
  target_type          = var.target_type
  deregistration_delay = var.deregistration_delay

  health_check {
    enabled             = true
    path                = var.health_check_path
    port                = "traffic-port" # same port the users' traffic goes to
    protocol            = "HTTP"
    matcher             = var.health_check_matcher
    interval            = var.health_check_interval
    timeout             = 5
    healthy_threshold   = var.healthy_threshold
    unhealthy_threshold = var.unhealthy_threshold
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-blue" })
}

resource "aws_lb_target_group" "green" {
  # checkov:skip=CKV_AWS_378:ALB to app traffic stays inside our private VPC; HTTPS ends at the ALB/CloudFront
  count = var.create_green_target_group ? 1 : 0

  name                 = "${local.short_prefix}-green"
  port                 = var.target_port
  protocol             = "HTTP"
  vpc_id               = var.vpc_id
  target_type          = var.target_type
  deregistration_delay = var.deregistration_delay

  health_check {
    enabled             = true
    path                = var.health_check_path
    port                = "traffic-port"
    protocol            = "HTTP"
    matcher             = var.health_check_matcher
    interval            = var.health_check_interval
    timeout             = 5
    healthy_threshold   = var.healthy_threshold
    unhealthy_threshold = var.unhealthy_threshold
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-green" })
}

# -----------------------------------------------------------------------------
# Listeners - "when a user arrives on port X, do Y".
# -----------------------------------------------------------------------------

# Port 80 (HTTP) - normal releases (Project 1). Terraform owns this listener:
#   no certificate -> send users to the servers (blue target group)
#   certificate    -> tell the browser "go to HTTPS instead" (redirect)
resource "aws_lb_listener" "http" {
  count = var.create_green_target_group ? 0 : 1

  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = local.https_enabled ? "redirect" : "forward"
    target_group_arn = local.https_enabled ? null : aws_lb_target_group.blue.arn

    dynamic "redirect" {
      for_each = local.https_enabled ? [1] : []
      content {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }

  tags = var.tags
}

# Port 80 (HTTP) - blue/green releases (Project 3).
# Terraform creates it pointing at blue. After that, CodeDeploy switches it
# between blue and green on EVERY release. "ignore_changes" tells Terraform:
# do not switch it back - otherwise the next apply would send users to the
# old, empty target group.
# Blue/green is used without a certificate here (Project 3 gets HTTPS from
# CloudFront), so a certificate is refused with a clear message.
resource "aws_lb_listener" "http_blue_green" {
  # checkov:skip=CKV_AWS_2:Practice project, no own domain so no certificate; only CloudFront can reach this listener
  # checkov:skip=CKV_AWS_103:Practice project, no own domain so no certificate; TLS 1.2+ is enforced by CloudFront
  count = var.create_green_target_group ? 1 : 0

  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.blue.arn
  }

  lifecycle {
    ignore_changes = [default_action]

    precondition {
      condition     = var.certificate_arn == null
      error_message = "Blue/green (create_green_target_group = true) is built for HTTP behind CloudFront. Leave certificate_arn empty."
    }
  }

  tags = var.tags
}

# Port 443 (HTTPS) - only when a certificate is given.
resource "aws_lb_listener" "https" {
  count = local.https_enabled ? 1 : 0

  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = var.ssl_policy
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.blue.arn
  }

  tags = var.tags
}

# Test port (Project 3 only) - lets a new release be tested on the green
# group before real users are moved to it.
resource "aws_lb_listener" "test" {
  # checkov:skip=CKV_AWS_2:Not built in our projects (test_listener_port is null); its port is not opened anyway
  # checkov:skip=CKV_AWS_103:Not built in our projects (test_listener_port is null); its port is not opened anyway
  count = var.create_green_target_group && var.test_listener_port != null ? 1 : 0

  load_balancer_arn = aws_lb.this.arn
  port              = var.test_listener_port
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.green[0].arn
  }

  # CodeDeploy switches this one too - Terraform must not switch it back.
  lifecycle {
    ignore_changes = [default_action]
  }

  tags = var.tags
}