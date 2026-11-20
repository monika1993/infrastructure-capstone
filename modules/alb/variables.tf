# -----------------------------------------------------------------------------
# variables.tf (module: alb)
# The questions this module asks. One call = one load balancer with its
# target group(s) and listeners.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in names, e.g. 'retailco-webapp-dev'. Shortened automatically if needed (AWS allows 32 characters)."
  type        = string
}

variable "vpc_id" {
  description = "The VPC (from the vpc module)."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets the load balancer sits in - the PUBLIC subnets, at least 2 AZs."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "subnet_ids needs at least 2 subnets in different AZs."
  }
}

variable "security_group_ids" {
  description = "Security groups for the load balancer (the ALB guard from the security-groups module)."
  type        = list(string)
}

variable "internal" {
  description = "false = faces the internet (normal website). true = only reachable inside the VPC."
  type        = bool
  default     = false
}

variable "target_port" {
  description = "Port the app listens on. The load balancer forwards traffic here."
  type        = number
  default     = 80
}

variable "target_type" {
  description = "What receives traffic: 'instance' for EC2 servers (Project 1), 'ip' for containers on ECS Fargate (Project 3)."
  type        = string
  default     = "instance"

  validation {
    condition     = contains(["instance", "ip"], var.target_type)
    error_message = "target_type must be 'instance' or 'ip'."
  }
}

variable "health_check_path" {
  description = "Web page the load balancer checks on each server, e.g. '/' or '/health'. A server that does not answer is taken out of service."
  type        = string
  default     = "/"
}

variable "health_check_matcher" {
  description = "HTTP answer code(s) that mean 'healthy', e.g. '200' or '200-299'."
  type        = string
  default     = "200"
}

variable "health_check_interval" {
  description = "Seconds between health checks."
  type        = number
  default     = 15
}

variable "healthy_threshold" {
  description = "Checks in a row that must pass before a server receives traffic."
  type        = number
  default     = 2
}

variable "unhealthy_threshold" {
  description = "Checks in a row that must fail before a server is taken out."
  type        = number
  default     = 3
}

variable "deregistration_delay" {
  description = "Seconds to let in-flight requests finish before a server is removed."
  type        = number
  default     = 30
}

variable "certificate_arn" {
  description = "HTTPS certificate (from ACM). null = HTTP only. When set: HTTPS on 443 and HTTP 80 redirects to HTTPS."
  type        = string
  default     = null
}

variable "ssl_policy" {
  description = "Which TLS versions/ciphers HTTPS allows (only used with a certificate)."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "access_logs_bucket" {
  description = "S3 bucket name for access logs (from the s3 module). null = no access logs."
  type        = string
  default     = null
}

variable "enable_deletion_protection" {
  description = "true = AWS refuses to delete the load balancer (protects prod). Must be false to destroy."
  type        = bool
  default     = false
}

variable "idle_timeout" {
  description = "Seconds an idle connection stays open."
  type        = number
  default     = 60
}

variable "create_green_target_group" {
  description = "Project 3 (blue/green releases): also create a second 'green' target group. Leave false for Project 1."
  type        = bool
  default     = false
}

variable "test_listener_port" {
  description = "Project 3 (blue/green): optional extra port that sends traffic to the green group for testing. null = none."
  type        = number
  default     = null
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}