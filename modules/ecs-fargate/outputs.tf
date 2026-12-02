# -----------------------------------------------------------------------------
# outputs.tf (module: ecs-fargate)
# Values this module hands back:
#   codedeploy (Step 7) -> cluster_name, service_name
#   pipeline   (Step 7) -> task_definition_family, container_name/port
#   monitoring (Step 9) -> cluster_name, service_name
# -----------------------------------------------------------------------------

output "cluster_name" {
  description = "Name of the ECS cluster."
  value       = aws_ecs_cluster.this.name
}

output "cluster_arn" {
  description = "ARN of the ECS cluster."
  value       = aws_ecs_cluster.this.arn
}

output "service_name" {
  description = "Name of the ECS service."
  value       = aws_ecs_service.this.name
}

output "task_definition_family" {
  description = "Family name of the recipe. Each release adds a new numbered revision to it."
  value       = aws_ecs_task_definition.this.family
}

output "task_definition_arn" {
  description = "The FIRST revision (created by Terraform). Later revisions come from releases."
  value       = aws_ecs_task_definition.this.arn
}

output "container_name" {
  description = "Name of the app container (CodeDeploy needs it)."
  value       = var.container_name
}

output "container_port" {
  description = "Port of the app container (CodeDeploy needs it)."
  value       = var.container_port
}

output "execution_role_arn" {
  description = "Start-up role (pull image, write logs, read secrets)."
  value       = aws_iam_role.execution.arn
}

output "task_role_arn" {
  description = "App role (what the running app may do in AWS)."
  value       = aws_iam_role.task.arn
}

output "log_group_name" {
  description = "CloudWatch log group with the app's output."
  value       = aws_cloudwatch_log_group.app.name
}