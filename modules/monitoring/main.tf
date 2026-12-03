# -----------------------------------------------------------------------------
# main.tf (module: monitoring)
#
# Watches the app and emails the team when something is wrong:
#
#   Load balancer ─┐                          ┌─► ALARM email ─► team
#   Servers ───────┼─► CloudWatch metrics ─► Alarms ─► SNS topic
#   Database ──────┘   (numbers every minute)  └─► OK email (problem over)
#
#   Alarm ....... "if this number goes past this line for this long, shout"
#   Dashboard ... one page of graphs for a quick health check
#
# Each alarm has a plain description saying what it means and what to check.
# -----------------------------------------------------------------------------

data "aws_region" "current" {}

locals {
  alarm_actions = [var.alarm_topic_arn]
  ok_actions    = var.send_ok_notifications ? [var.alarm_topic_arn] : []

  # Plain on/off switches - always known during plan.
  watch_alb = var.enable_load_balancer_alarms
  watch_tg  = var.enable_load_balancer_alarms && var.enable_target_group_alarms
  watch_db  = var.enable_database_alarms
  watch_ecs = var.enable_ecs_alarms
}

# =============================================================================
# 1. ERRORS - the website is returning server errors (HTTP 5xx)
# =============================================================================

# 5xx made by the LOAD BALANCER itself (e.g. 502/503: no healthy server answered).
resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  count = local.watch_alb ? 1 : 0

  alarm_name        = "${var.name_prefix}-alb-5xx-errors"
  alarm_description = "Users are getting errors from the load balancer (502/503/504) - usually no healthy server could answer. Check the target group health and the servers."

  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_ELB_5XX_Count"
  dimensions          = { LoadBalancer = var.alb_arn_suffix }
  statistic           = "Sum"
  period              = 300 # 5 minutes
  evaluation_periods  = 1
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.alb_5xx_threshold
  treat_missing_data  = "notBreaching" # no data = no errors

  alarm_actions = local.alarm_actions
  ok_actions    = local.ok_actions
  tags          = var.tags
}

# 5xx made by the APP on the servers (the app itself crashed or failed).
resource "aws_cloudwatch_metric_alarm" "target_5xx" {
  count = local.watch_alb ? 1 : 0

  alarm_name        = "${var.name_prefix}-app-5xx-errors"
  alarm_description = "The app on the servers is returning errors (HTTP 5xx). Check the app logs on the servers (Session Manager)."

  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_Target_5XX_Count"
  dimensions          = { LoadBalancer = var.alb_arn_suffix }
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.alb_5xx_threshold
  treat_missing_data  = "notBreaching"

  alarm_actions = local.alarm_actions
  ok_actions    = local.ok_actions
  tags          = var.tags
}

# =============================================================================
# 2. UNHEALTHY SERVERS - the load balancer's health check is failing
# =============================================================================

# At least one server is failing its health check.
resource "aws_cloudwatch_metric_alarm" "unhealthy_hosts" {
  count = local.watch_tg ? 1 : 0

  alarm_name        = "${var.name_prefix}-unhealthy-servers"
  alarm_description = "One or more servers are failing the load balancer health check. Auto Scaling should replace them automatically - check it does."

  namespace = "AWS/ApplicationELB"
  dimensions = {
    LoadBalancer = var.alb_arn_suffix
    TargetGroup  = var.target_group_arn_suffix
  }
  metric_name         = "UnHealthyHostCount"
  statistic           = "Maximum"
  period              = 60 # every minute
  evaluation_periods  = 3  # 3 minutes in a row, to ignore short blips
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.unhealthy_host_threshold
  treat_missing_data  = "notBreaching"

  alarm_actions = local.alarm_actions
  ok_actions    = local.ok_actions
  tags          = var.tags
}

# NO healthy servers at all = the website is down.
resource "aws_cloudwatch_metric_alarm" "no_healthy_hosts" {
  count = local.watch_tg ? 1 : 0

  alarm_name        = "${var.name_prefix}-site-down-no-healthy-servers"
  alarm_description = "URGENT: there are NO healthy servers - the website is down. Check the Auto Scaling Group and the servers' start-up."

  namespace = "AWS/ApplicationELB"
  dimensions = {
    LoadBalancer = var.alb_arn_suffix
    TargetGroup  = var.target_group_arn_suffix
  }
  metric_name         = "HealthyHostCount"
  statistic           = "Minimum"
  period              = 60
  evaluation_periods  = 3
  comparison_operator = "LessThanThreshold"
  threshold           = 1
  treat_missing_data  = "breaching" # no data here is suspicious = treat as down

  alarm_actions = local.alarm_actions
  ok_actions    = local.ok_actions
  tags          = var.tags
}

# =============================================================================
# 3. DATABASE - low disk space and very busy CPU
# =============================================================================

resource "aws_cloudwatch_metric_alarm" "rds_free_storage" {
  count = local.watch_db ? 1 : 0

  alarm_name        = "${var.name_prefix}-db-low-disk"
  alarm_description = "The database has less than ${var.rds_free_storage_threshold_gb} GB of free disk. If it fills up, the app stops working. Increase storage or clean up data."

  namespace           = "AWS/RDS"
  metric_name         = "FreeStorageSpace"
  dimensions          = { DBInstanceIdentifier = var.db_instance_identifier }
  statistic           = "Minimum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "LessThanThreshold"
  threshold           = var.rds_free_storage_threshold_gb * 1024 * 1024 * 1024 # GB -> bytes
  treat_missing_data  = "missing"

  alarm_actions = local.alarm_actions
  ok_actions    = local.ok_actions
  tags          = var.tags
}

resource "aws_cloudwatch_metric_alarm" "rds_cpu" {
  count = local.watch_db ? 1 : 0

  alarm_name        = "${var.name_prefix}-db-high-cpu"
  alarm_description = "Database CPU has been above ${var.rds_cpu_threshold_percent}% for 15 minutes. The app may be slow. Check for heavy queries or a bigger instance size."

  namespace           = "AWS/RDS"
  metric_name         = "CPUUtilization"
  dimensions          = { DBInstanceIdentifier = var.db_instance_identifier }
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 3
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.rds_cpu_threshold_percent
  treat_missing_data  = "missing"

  alarm_actions = local.alarm_actions
  ok_actions    = local.ok_actions
  tags          = var.tags
}

# =============================================================================
# 4. ECS (Project 3) - the app's containers are working too hard
# AWS/ECS reports these for every service, no extra cost or setting needed.
# =============================================================================

resource "aws_cloudwatch_metric_alarm" "ecs_cpu" {
  count = local.watch_ecs ? 1 : 0

  alarm_name        = "${var.name_prefix}-app-high-cpu"
  alarm_description = "The app's containers have used more than ${var.ecs_cpu_threshold_percent}% CPU for 10 minutes. Autoscaling should add tasks - check it reached max_count. If so, raise max_count or the task CPU."

  namespace = "AWS/ECS"
  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_service_name
  }
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.ecs_cpu_threshold_percent
  treat_missing_data  = "missing"

  alarm_actions = local.alarm_actions
  ok_actions    = local.ok_actions
  tags          = var.tags
}

resource "aws_cloudwatch_metric_alarm" "ecs_memory" {
  count = local.watch_ecs ? 1 : 0

  alarm_name        = "${var.name_prefix}-app-high-memory"
  alarm_description = "The app's containers have used more than ${var.ecs_memory_threshold_percent}% of their memory for 10 minutes. If memory runs out, tasks are killed and restarted. Raise the task memory or look for a memory leak."

  namespace = "AWS/ECS"
  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_service_name
  }
  metric_name         = "MemoryUtilization"
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.ecs_memory_threshold_percent
  treat_missing_data  = "missing"

  alarm_actions = local.alarm_actions
  ok_actions    = local.ok_actions
  tags          = var.tags
}

# =============================================================================
# 5. DASHBOARD - one page of graphs
# =============================================================================
locals {
  region = data.aws_region.current.region

  # Each widget is one graph. Only graphs for things we watch are included.
  widgets = concat(
    local.watch_alb ? [
      {
        type = "metric", width = 12, height = 6
        properties = {
          title  = "Website requests and errors"
          region = local.region
          stat   = "Sum"
          period = 60
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.alb_arn_suffix],
            ["AWS/ApplicationELB", "HTTPCode_ELB_5XX_Count", "LoadBalancer", var.alb_arn_suffix],
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", var.alb_arn_suffix],
          ]
        }
      }
    ] : [],
    local.watch_tg ? [
      {
        type = "metric", width = 12, height = 6
        properties = {
          title  = "Healthy vs unhealthy servers"
          region = local.region
          stat   = "Minimum"
          period = 60
          metrics = [
            ["AWS/ApplicationELB", "HealthyHostCount", "TargetGroup", var.target_group_arn_suffix, "LoadBalancer", var.alb_arn_suffix],
            ["AWS/ApplicationELB", "UnHealthyHostCount", "TargetGroup", var.target_group_arn_suffix, "LoadBalancer", var.alb_arn_suffix],
          ]
        }
      }
    ] : [],
    var.asg_name != null ? [
      {
        type = "metric", width = 12, height = 6
        properties = {
          title   = "Web servers - average CPU %"
          region  = local.region
          stat    = "Average"
          period  = 300
          metrics = [["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", var.asg_name]]
        }
      }
    ] : [],
    local.watch_db ? [
      {
        type = "metric", width = 12, height = 6
        properties = {
          title  = "Database - free disk (bytes) and CPU %"
          region = local.region
          stat   = "Average"
          period = 300
          metrics = [
            ["AWS/RDS", "FreeStorageSpace", "DBInstanceIdentifier", var.db_instance_identifier],
            ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.db_instance_identifier, { yAxis = "right" }],
          ]
        }
      }
    ] : [],
    local.watch_ecs ? [
      {
        type = "metric", width = 12, height = 6
        properties = {
          title  = "App containers (ECS) - CPU % and memory %"
          region = local.region
          stat   = "Average"
          period = 300
          metrics = [
            ["AWS/ECS", "CPUUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name],
            ["AWS/ECS", "MemoryUtilization", "ClusterName", var.ecs_cluster_name, "ServiceName", var.ecs_service_name],
          ]
        }
      }
    ] : [],
  )
}

resource "aws_cloudwatch_dashboard" "this" {
  count = var.create_dashboard ? 1 : 0

  dashboard_name = "${var.name_prefix}-overview"
  dashboard_body = jsonencode({ widgets = local.widgets })
}