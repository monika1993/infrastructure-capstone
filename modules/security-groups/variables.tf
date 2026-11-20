# -----------------------------------------------------------------------------
# variables.tf (module: security-groups)
# The questions this module asks. One call = the 3 firewalls for a
# three-tier app: load balancer, app servers, database.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every name, e.g. 'retailco-webapp-dev'."
  type        = string
}

variable "vpc_id" {
  description = "The VPC the security groups belong to (from the vpc module)."
  type        = string
}

variable "alb_ingress_ports" {
  description = "Ports the load balancer accepts from users. 80 = HTTP. Add 443 (HTTPS) once the client has a domain and certificate."
  type        = list(number)
  default     = [80]

  validation {
    condition     = length(var.alb_ingress_ports) > 0 && alltrue([for p in var.alb_ingress_ports : p >= 1 && p <= 65535])
    error_message = "alb_ingress_ports must contain at least one port between 1 and 65535."
  }
}

variable "alb_ingress_cidr_blocks" {
  description = "Who may reach the load balancer, as IP ranges. [\"0.0.0.0/0\"] = the whole internet. Use your office IP (e.g. [\"203.0.113.10/32\"]) to make dev private."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = alltrue([for c in var.alb_ingress_cidr_blocks : can(cidrhost(c, 0))])
    error_message = "Every entry in alb_ingress_cidr_blocks must be a valid IP range, e.g. 0.0.0.0/0 or 203.0.113.10/32."
  }
}

variable "alb_ingress_prefix_list_ids" {
  description = "Optional AWS-managed IP lists allowed to reach the load balancer. Project 3 uses this for 'CloudFront only'. Leave empty normally."
  type        = list(string)
  default     = []
}

variable "app_port" {
  description = "Port the app servers listen on. The load balancer sends traffic (and health checks) here."
  type        = number
  default     = 80

  validation {
    condition     = var.app_port >= 1 && var.app_port <= 65535
    error_message = "app_port must be between 1 and 65535."
  }
}

variable "db_port" {
  description = "Port the database listens on. 5432 = PostgreSQL, 3306 = MySQL."
  type        = number
  default     = 5432

  validation {
    condition     = var.db_port >= 1 && var.db_port <= 65535
    error_message = "db_port must be between 1 and 65535."
  }
}

variable "app_egress_https_cidr_blocks" {
  description = "Where app servers may make HTTPS (443) calls out to: software updates, AWS services, Session Manager. Goes through the NAT gateway."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}