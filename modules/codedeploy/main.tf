# -----------------------------------------------------------------------------
# main.tf (module: codedeploy)
#
# Blue/green releases for an ECS service:
#
#   1. a new recipe (task definition) arrives, e.g. from the GitHub pipeline
#   2. CodeDeploy starts NEW tasks in the GREEN target group
#   3. green tasks pass the health checks
#   4. CodeDeploy switches port 80 from blue to green (all at once, or 10%
#      first in prod) - users now get the new version
#   5. the OLD (blue) tasks are kept for a few minutes: instant rollback
#   6. then the old tasks are stopped; next release goes the other way
#   Something fails (or an alarm fires) -> automatic rollback to the old version
#
# Creates:
#   CodeDeploy application ........ a named container for releases
#   CodeDeploy service role ....... lets CodeDeploy change ECS and the ALB
#   Deployment group .............. WHAT to release (service, listener,
#                                   blue + green) and HOW (speed, rollback)
#   GitHub release role (optional)  what the app repo's pipeline may do:
#                                   push the image, add a recipe, start a release
# -----------------------------------------------------------------------------

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
data "aws_partition" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region
}

# -----------------------------------------------------------------------------
# Application
# -----------------------------------------------------------------------------
resource "aws_codedeploy_app" "this" {
  name             = var.name_prefix
  compute_platform = "ECS"
  tags             = var.tags
}

# -----------------------------------------------------------------------------
# CodeDeploy's own role - AWS's standard permission set for ECS blue/green
# (start/stop task sets, change listeners, read alarms).
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "codedeploy_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["codedeploy.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "codedeploy" {
  name               = "${var.name_prefix}-codedeploy"
  assume_role_policy = data.aws_iam_policy_document.codedeploy_assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "codedeploy" {
  role       = aws_iam_role.codedeploy.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AWSCodeDeployRoleForECS"
}

# -----------------------------------------------------------------------------
# Deployment group - what to release, and how.
# -----------------------------------------------------------------------------
resource "aws_codedeploy_deployment_group" "this" {
  app_name               = aws_codedeploy_app.this.name
  deployment_group_name  = "${var.name_prefix}-web"
  service_role_arn       = aws_iam_role.codedeploy.arn
  deployment_config_name = var.deployment_config_name

  deployment_style {
    deployment_type   = "BLUE_GREEN"
    deployment_option = "WITH_TRAFFIC_CONTROL" # move users through the load balancer
  }

  blue_green_deployment_config {
    # Move users as soon as green is healthy (no manual "go" button).
    deployment_ready_option {
      action_on_timeout = "CONTINUE_DEPLOYMENT"
    }

    # Keep the old tasks for a while after success, then stop them.
    terminate_blue_instances_on_deployment_success {
      action                           = "TERMINATE"
      termination_wait_time_in_minutes = var.blue_termination_wait_minutes
    }
  }

  # Something went wrong -> put the old version back automatically.
  auto_rollback_configuration {
    enabled = true
    events  = ["DEPLOYMENT_FAILURE", "DEPLOYMENT_STOP_ON_ALARM"]
  }

  # Optional (Step 9): alarms that stop and roll back a release.
  dynamic "alarm_configuration" {
    for_each = length(var.rollback_alarm_names) > 0 ? [1] : []
    content {
      enabled = true
      alarms  = var.rollback_alarm_names
    }
  }

  ecs_service {
    cluster_name = var.ecs_cluster_name
    service_name = var.ecs_service_name
  }

  load_balancer_info {
    target_group_pair_info {
      prod_traffic_route {
        listener_arns = var.listener_arns
      }

      target_group {
        name = var.blue_target_group_name
      }

      target_group {
        name = var.green_target_group_name
      }
    }
  }

  tags = var.tags

  # The role's permissions must exist before CodeDeploy checks them.
  depends_on = [aws_iam_role_policy_attachment.codedeploy]
}

# -----------------------------------------------------------------------------
# GitHub release role (only when github_deploy_subjects is given).
# Logs in with OIDC (no stored keys), and may ONLY:
#   - push images to OUR image store
#   - read and add revisions of OUR recipe, handing over OUR two app roles
#   - start and watch releases in OUR deployment group
# -----------------------------------------------------------------------------
data "aws_iam_openid_connect_provider" "github" {
  count = length(var.github_deploy_subjects) > 0 ? 1 : 0
  url   = "https://token.actions.githubusercontent.com"
}

data "aws_iam_policy_document" "github_trust" {
  count = length(var.github_deploy_subjects) > 0 ? 1 : 0

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github[0].arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = var.github_deploy_subjects
    }
  }
}

resource "aws_iam_role" "github_deploy" {
  count = length(var.github_deploy_subjects) > 0 ? 1 : 0

  name               = "${var.name_prefix}-github-release"
  description        = "GitHub Actions: build, push and release the app with CodeDeploy (${var.name_prefix})"
  assume_role_policy = data.aws_iam_policy_document.github_trust[0].json
  tags               = var.tags
}

data "aws_iam_policy_document" "github_deploy" {
  count = length(var.github_deploy_subjects) > 0 ? 1 : 0

  # Log Docker in to ECR (this action cannot be limited to one store).
  statement {
    sid       = "EcrLogin"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  # Push images to our store only.
  statement {
    sid = "EcrPushOurStore"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage",
      "ecr:DescribeImages",
    ]
    resources = [var.ecr_repository_arn]
  }

  # Read the current recipe and register a new revision of it.
  # (AWS does not allow limiting these two actions to one recipe.)
  statement {
    sid       = "EcsRecipe"
    actions   = ["ecs:DescribeTaskDefinition", "ecs:RegisterTaskDefinition"]
    resources = ["*"]
  }

  # Hand our two app roles to ECS inside the new recipe - nothing else.
  statement {
    sid       = "PassOurAppRoles"
    actions   = ["iam:PassRole"]
    resources = var.pass_role_arns

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ecs-tasks.amazonaws.com"]
    }
  }

  # Start and watch releases in our deployment group only.
  statement {
    sid = "CodeDeployRelease"
    actions = [
      "codedeploy:CreateDeployment",
      "codedeploy:GetDeployment",
      "codedeploy:GetDeploymentGroup",
      "codedeploy:GetDeploymentConfig",
      "codedeploy:RegisterApplicationRevision",
      "codedeploy:GetApplicationRevision",
    ]
    resources = [
      aws_codedeploy_app.this.arn,
      "arn:${data.aws_partition.current.partition}:codedeploy:${local.region}:${local.account_id}:deploymentgroup:${aws_codedeploy_app.this.name}/${aws_codedeploy_deployment_group.this.deployment_group_name}",
      "arn:${data.aws_partition.current.partition}:codedeploy:${local.region}:${local.account_id}:deploymentconfig:*",
    ]
  }

  # Read the service (to show what is running).
  statement {
    sid       = "EcsReadService"
    actions   = ["ecs:DescribeServices"]
    resources = ["arn:${data.aws_partition.current.partition}:ecs:${local.region}:${local.account_id}:service/${var.ecs_cluster_name}/${var.ecs_service_name}"]
  }
}

resource "aws_iam_role_policy" "github_deploy" {
  count = length(var.github_deploy_subjects) > 0 ? 1 : 0

  name   = "release-app"
  role   = aws_iam_role.github_deploy[0].id
  policy = data.aws_iam_policy_document.github_deploy[0].json
}