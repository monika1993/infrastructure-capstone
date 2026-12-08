# -----------------------------------------------------------------------------
# main.tf (module: ecs-fargate)
#
# Runs one app as containers on Fargate - AWS runs the servers, we only say
# "run N copies of this container":
#
#   Cluster ............. a named group for our services
#   Log group ........... where the container's output goes (encrypted)
#   Start-up role ....... used by ECS to START a task: pull the image,
#   (execution role)      write logs, read the secrets
#   App role ............ used by the app WHILE it runs (task role)
#   Task definition ..... the RECIPE: image, CPU, memory, port, settings
#   Service ............. keeps N tasks running from the recipe, in the
#                         private subnets, registered in the load balancer
#   Autoscaling ......... adds/removes tasks to keep CPU near a target
#
#   Load balancer ──► target group (blue) ──► task  task   (private subnets)
#                                               │
#                                               ├──► database (password from Secrets Manager)
#                                               └──► logs ──► CloudWatch
#
# IMPORTANT - who changes what after the first apply:
#   Terraform ... creates everything and the FIRST version of the app
#   CodeDeploy .. every release after that: new image, blue <-> green switch
#   Autoscaling . the number of running tasks
# So the service ignores changes to those three things (see "lifecycle").
# -----------------------------------------------------------------------------

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id   = data.aws_caller_identity.current.account_id
  region       = data.aws_region.current.region
  service_name = "${var.name_prefix}-${var.container_name}"
}

# -----------------------------------------------------------------------------
# Cluster
# -----------------------------------------------------------------------------
resource "aws_ecs_cluster" "this" {
  # checkov:skip=CKV_AWS_65:Container Insights costs money; our CPU/memory alarms cover what we watch
  name = var.name_prefix

  setting {
    name  = "containerInsights"
    value = var.container_insights ? "enabled" : "disabled"
  }

  tags = merge(var.tags, { Name = var.name_prefix })
}

# -----------------------------------------------------------------------------
# Log group - everything the app prints ends up here.
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "app" {
  # checkov:skip=CKV_AWS_338:Short retention on purpose (cost); set by app_log_retention_days
  name              = "/ecs/${local.service_name}"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.kms_key_arn
  tags              = var.tags
}

# -----------------------------------------------------------------------------
# Who may use the two roles? Only ECS tasks of THIS account.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

# -----------------------------------------------------------------------------
# Start-up role (execution role) - used by ECS, not by the app.
# -----------------------------------------------------------------------------
resource "aws_iam_role" "execution" {
  name               = "${local.service_name}-execution"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

# AWS's standard set: pull images from ECR, write to CloudWatch Logs.
resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Read exactly our secrets (and unlock them with our key, only through
# Secrets Manager). Only created when there are secrets.
data "aws_iam_policy_document" "read_secrets" {
  statement {
    sid       = "ReadAppSecrets"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = length(var.secret_arns) > 0 ? var.secret_arns : ["arn:aws:secretsmanager:${local.region}:${local.account_id}:secret:none"]
  }

  dynamic "statement" {
    for_each = var.kms_key_arn == null ? [] : [1]
    content {
      sid       = "DecryptSecretsViaSecretsManager"
      actions   = ["kms:Decrypt"]
      resources = [var.kms_key_arn]

      condition {
        test     = "StringEquals"
        variable = "kms:ViaService"
        values   = ["secretsmanager.${local.region}.amazonaws.com"]
      }
    }
  }
}

resource "aws_iam_role_policy" "read_secrets" {
  count = length(var.secret_arns) > 0 ? 1 : 0

  name   = "read-app-secrets"
  role   = aws_iam_role.execution.id
  policy = data.aws_iam_policy_document.read_secrets.json
}

# -----------------------------------------------------------------------------
# App role (task role) - what the running app itself may do in AWS.
# Nothing by default. With execute-command on: open a Session Manager
# channel, so we can get a shell inside the container for checks.
# -----------------------------------------------------------------------------
resource "aws_iam_role" "task" {
  name               = "${local.service_name}-task"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "execute_command" {
  statement {
    sid = "EcsExecSessionManagerChannel"
    actions = [
      "ssmmessages:CreateControlChannel",
      "ssmmessages:CreateDataChannel",
      "ssmmessages:OpenControlChannel",
      "ssmmessages:OpenDataChannel",
    ]
    resources = ["*"] # these actions do not support narrower resources
  }
}

resource "aws_iam_role_policy" "execute_command" {
  count = var.enable_execute_command ? 1 : 0

  name   = "ecs-execute-command"
  role   = aws_iam_role.task.id
  policy = data.aws_iam_policy_document.execute_command.json
}

# -----------------------------------------------------------------------------
# Task definition - the recipe for ONE copy of the app.
# Settings are sorted by name, so the recipe only changes when a value does.
# -----------------------------------------------------------------------------
resource "aws_ecs_task_definition" "this" {
  family                   = local.service_name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc" # every task gets its own private IP
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = var.cpu_architecture
  }

  container_definitions = jsonencode([
    {
      name      = var.container_name
      image     = var.container_image
      essential = true

      portMappings = [
        { containerPort = var.container_port, protocol = "tcp" }
      ]

      environment = [for k in sort(keys(var.environment)) : { name = k, value = var.environment[k] }]
      secrets     = [for k in sort(keys(var.secrets)) : { name = k, valueFrom = var.secrets[k] }]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.app.name
          awslogs-region        = local.region
          awslogs-stream-prefix = var.container_name
        }
      }

      # A tiny "init" process inside the container - recommended for
      # execute-command and for clean shutdowns.
      linuxParameters = { initProcessEnabled = true }
    }
  ])

  tags = var.tags
}

# -----------------------------------------------------------------------------
# Service - keeps the tasks running and registered in the load balancer.
# -----------------------------------------------------------------------------
resource "aws_ecs_service" "this" {
  name            = local.service_name
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"
  # platform_version is left out on purpose: AWS uses the latest one by
  # default. Writing "LATEST" here made Terraform want to "fix" it after every
  # CodeDeploy release (AWS then reports e.g. "1.4.0"), which a CodeDeploy
  # service does not allow.
  health_check_grace_period_seconds = var.health_check_grace_seconds
  enable_execute_command            = var.enable_execute_command
  enable_ecs_managed_tags           = true
  propagate_tags                    = "SERVICE"

  deployment_controller {
    type = var.deployment_controller
  }

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = var.security_group_ids
    assign_public_ip = false # private subnets; outbound via the NAT gateway
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = var.container_name
    container_port   = var.container_port
  }

  # After the first apply, these are changed by others - Terraform must not
  # change them back:
  #   task_definition .. CodeDeploy releases new versions
  #   load_balancer .... CodeDeploy switches between blue and green
  #   desired_count .... autoscaling adds and removes tasks
  lifecycle {
    ignore_changes = [task_definition, load_balancer, desired_count]
  }

  tags = merge(var.tags, { Name = local.service_name })

  depends_on = [aws_iam_role_policy_attachment.execution, aws_iam_role_policy.read_secrets]
}

# -----------------------------------------------------------------------------
# Autoscaling - keep the average CPU near the target, between min and max.
# -----------------------------------------------------------------------------
resource "aws_appautoscaling_target" "this" {
  service_namespace  = "ecs"
  resource_id        = "service/${aws_ecs_cluster.this.name}/${aws_ecs_service.this.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  min_capacity       = var.min_count
  max_capacity       = var.max_count

  tags = var.tags
}

resource "aws_appautoscaling_policy" "cpu" {
  name               = "${local.service_name}-cpu"
  policy_type        = "TargetTrackingScaling"
  service_namespace  = aws_appautoscaling_target.this.service_namespace
  resource_id        = aws_appautoscaling_target.this.resource_id
  scalable_dimension = aws_appautoscaling_target.this.scalable_dimension

  target_tracking_scaling_policy_configuration {
    target_value       = var.cpu_target_percent
    scale_in_cooldown  = 300 # wait 5 minutes before removing a task
    scale_out_cooldown = 60  # add tasks quickly

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
  }
}