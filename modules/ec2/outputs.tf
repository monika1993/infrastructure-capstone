# -----------------------------------------------------------------------------
# outputs.tf (module: ec2)
# Values this module hands back. The monitoring module (step 9) uses
# asg_name for alarms; you use it to find the servers.
# -----------------------------------------------------------------------------

output "asg_name" {
  description = "Name of the Auto Scaling Group."
  value       = aws_autoscaling_group.this.name
}

output "launch_template_id" {
  description = "ID of the launch template (the server recipe)."
  value       = aws_launch_template.this.id
}

output "launch_template_latest_version" {
  description = "Newest version number of the recipe."
  value       = aws_launch_template.this.latest_version
}

output "iam_role_name" {
  description = "Name of the servers' IAM role."
  value       = aws_iam_role.this.name
}

output "iam_role_arn" {
  description = "ARN of the servers' IAM role."
  value       = aws_iam_role.this.arn
}

output "ami_id" {
  description = "Operating-system image the servers use."
  value       = data.aws_ssm_parameter.ami.insecure_value
}