# -----------------------------------------------------------------------------
# main.tf (module: ec2)
#
# Builds a self-healing group of identical web servers:
#
#   IAM role + instance profile .. the servers' "ID badge": lets them use
#                                  Session Manager (log in WITHOUT SSH keys)
#   Launch template .............. the RECIPE for one server: image, size,
#                                  disk, guard, badge, start-up script
#   Auto Scaling Group ........... keeps the right number of servers running
#                                  from the recipe, spread across AZs; replaces
#                                  any server the load balancer says is unhealthy
#   Scaling policy ............... adds/removes servers to keep CPU near a target
# -----------------------------------------------------------------------------

# Look up the newest Amazon Linux 2023 image ID (AWS publishes it here).
data "aws_ssm_parameter" "ami" {
  name = var.ami_ssm_parameter
}

# -----------------------------------------------------------------------------
# IAM role - the servers' ID badge
# -----------------------------------------------------------------------------

# "Who may wear this badge?" -> only EC2 servers.
data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = "${var.name_prefix}-app-role"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

# AWS's ready-made permission set for Session Manager (log in without SSH).
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Extra permissions passed in by the project (e.g. read the DB password, step 8).
resource "aws_iam_role_policy" "additional" {
  for_each = var.additional_policies

  name   = each.key
  role   = aws_iam_role.this.id
  policy = each.value
}

# The "holder" that attaches the role to a server (EC2 needs this wrapper).
resource "aws_iam_instance_profile" "this" {
  name = "${var.name_prefix}-app-profile"
  role = aws_iam_role.this.name
  tags = var.tags
}

# -----------------------------------------------------------------------------
# Launch template - the recipe for one server
# -----------------------------------------------------------------------------
resource "aws_launch_template" "this" {
  name                   = "${var.name_prefix}-app"
  description            = "Recipe for ${var.name_prefix} web servers"
  image_id               = data.aws_ssm_parameter.ami.insecure_value # plain AMI ID, not a secret
  instance_type          = var.instance_type
  vpc_security_group_ids = var.security_group_ids
  update_default_version = true
  # No key_name on purpose: no SSH keys. Log in with Session Manager instead.

  iam_instance_profile {
    arn = aws_iam_instance_profile.this.arn
  }

  # The start-up script, with the template values filled in.
  user_data = base64encode(templatefile("${path.module}/user_data.sh.tftpl", {
    app_port    = var.app_port
    app_name    = var.app_name
    environment = var.environment
    db_host     = var.db_host
    db_port     = var.db_port
  }))

  # Server information (metadata) only via the secure token method (IMDSv2).
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # The disk: modern type (gp3), encrypted, deleted with the server.
  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.root_volume_size_gb
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  monitoring {
    enabled = var.enable_detailed_monitoring
  }

  # Labels for the servers and disks this recipe creates.
  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.tags, { Name = "${var.name_prefix}-app" })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = merge(var.tags, { Name = "${var.name_prefix}-app-disk" })
  }

  tags = var.tags
}

# -----------------------------------------------------------------------------
# Auto Scaling Group - keeps the servers running and healthy
# -----------------------------------------------------------------------------
resource "aws_autoscaling_group" "this" {
  name                = "${var.name_prefix}-asg"
  vpc_zone_identifier = var.subnet_ids # spread across these private subnets / AZs
  min_size            = var.min_size
  max_size            = var.max_size
  desired_capacity    = var.desired_capacity
  target_group_arns   = var.target_group_arns # join the load balancer automatically

  # "ELB" = trust the load balancer's health check. A server that stops
  # answering is replaced automatically - no manual action.
  health_check_type         = "ELB"
  health_check_grace_period = var.health_check_grace_period

  launch_template {
    id      = aws_launch_template.this.id
    version = aws_launch_template.this.latest_version
  }

  # When the recipe changes, replace servers a few at a time,
  # always keeping at least half of them serving users (no downtime).
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-app"
    propagate_at_launch = true
  }

  lifecycle {
    # Auto scaling changes the number of servers by itself. Without this,
    # every "terraform apply" would reset it back to desired_capacity.
    ignore_changes = [desired_capacity]
  }
}

# -----------------------------------------------------------------------------
# Scaling policy - add or remove servers to keep average CPU near the target
# -----------------------------------------------------------------------------
resource "aws_autoscaling_policy" "cpu" {
  name                   = "${var.name_prefix}-cpu-target"
  autoscaling_group_name = aws_autoscaling_group.this.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = var.cpu_target_percent
  }
}