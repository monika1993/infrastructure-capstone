# -----------------------------------------------------------------------------
# outputs.tf (module)
# Values this module hands back. Other modules (ALB, EC2, RDS, EKS, ECS) will
# use these IDs, e.g. "put the database into module.vpc.database_subnet_ids".
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "IP range of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "availability_zones" {
  description = "AZs the subnets were created in."
  value       = local.azs
}

output "public_subnet_ids" {
  description = "Public subnet IDs (for the load balancer)."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Private subnet IDs (for app servers / containers)."
  value       = aws_subnet.private[*].id
}

output "database_subnet_ids" {
  description = "Database subnet IDs (for RDS)."
  value       = aws_subnet.database[*].id
}

output "public_subnet_cidrs" {
  description = "Public subnet IP ranges."
  value       = aws_subnet.public[*].cidr_block
}

output "private_subnet_cidrs" {
  description = "Private subnet IP ranges."
  value       = aws_subnet.private[*].cidr_block
}

output "database_subnet_cidrs" {
  description = "Database subnet IP ranges."
  value       = aws_subnet.database[*].cidr_block
}

output "private_route_table_ids" {
  description = "Private route table IDs (one per AZ)."
  value       = aws_route_table.private[*].id
}

output "database_route_table_id" {
  description = "Database route table ID."
  value       = aws_route_table.database.id
}

output "nat_gateway_public_ips" {
  description = "Public IPs the private subnets use when calling the internet (useful for allow-lists)."
  value       = aws_eip.nat[*].public_ip
}

output "flow_logs_log_group_name" {
  description = "CloudWatch log group with VPC flow logs (null if disabled)."
  value       = var.enable_flow_logs ? aws_cloudwatch_log_group.flow_logs[0].name : null
}