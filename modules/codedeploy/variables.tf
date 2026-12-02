# -----------------------------------------------------------------------------
# variables.tf (module: codedeploy)
# The questions this module asks. One call = blue/green releases for one
# ECS service, plus (optionally) the role a GitHub pipeline uses to release.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every name, e.g. 'retailco-ecs-dev'."
  type        = string
}

# ---- What to release --------------------------------------------------------

variable "ecs_cluster_name" {
  description = "ECS cluster of the service (from the ecs-fargate module)."
  type        = string
}

variable "ecs_service_name" {
  description = "ECS service to release (must use the CODE_DEPLOY deployment controller)."
  type        = string
}

variable "listener_arns" {
  description = "Load balancer listener(s) that real users come in on (port 80). CodeDeploy switches them from blue to green."
  type        = list(string)
}

variable "blue_target_group_name" {
  description = "Name of the blue target group (from the alb module)."
  type        = string
}

variable "green_target_group_name" {
  description = "Name of the green target group (from the alb module)."
  type        = string
}

# ---- How to release ---------------------------------------------------------

variable "deployment_config_name" {
  description = "How fast users move to the new version. CodeDeployDefault.ECSAllAtOnce (dev), CodeDeployDefault.ECSCanary10Percent5Minutes or CodeDeployDefault.ECSLinear10PercentEvery1Minutes (prod)."
  type        = string
  default     = "CodeDeployDefault.ECSAllAtOnce"
}

variable "blue_termination_wait_minutes" {
  description = "Minutes the OLD (blue) tasks are kept after a successful release - the time window for an instant rollback."
  type        = number
  default     = 5
}

variable "rollback_alarm_names" {
  description = "CloudWatch alarms that stop a release and roll back when they fire (added in Step 9). Empty = only roll back on failure."
  type        = list(string)
  default     = []
}

# ---- Who may release (GitHub pipeline) --------------------------------------

variable "github_deploy_subjects" {
  description = "GitHub repos/branches allowed to release, as OIDC 'sub' values, e.g. [\"repo:org/ecs-app:ref:refs/heads/main\"]. Empty = no pipeline role."
  type        = list(string)
  default     = []
}

variable "ecr_repository_arn" {
  description = "Image store the pipeline may push to (from the ecr module)."
  type        = string
  default     = null
}

variable "pass_role_arns" {
  description = "Roles the pipeline may hand to ECS in a new recipe: the start-up (execution) role and the app (task) role."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}