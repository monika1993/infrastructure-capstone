# -----------------------------------------------------------------------------
# variables.tf (module)
# These are the "inputs" of the module. Nothing client-specific is written in
# the module itself - every value comes in through these variables.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every resource name, e.g. 'retailco-webapp-dev'."
  type        = string
}

variable "vpc_cidr" {
  description = "IP address range for the whole VPC, e.g. '10.10.0.0/16'."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR block, for example 10.10.0.0/16."
  }
}

variable "az_count" {
  description = "How many Availability Zones (data centres) to spread subnets across. Minimum 2 so the app survives losing one."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 6
    error_message = "az_count must be between 2 and 6."
  }
}

variable "subnet_newbits" {
  description = <<-EOT
    How much smaller each subnet is than the VPC. With a /16 VPC and 8 newbits,
    every subnet is a /24 (251 usable IPs). Subnets are numbered automatically:
      public   -> 0, 1, 2 ...    (10.10.0.0/24,  10.10.1.0/24 ...)
      private  -> 10, 11, 12 ... (10.10.10.0/24, 10.10.11.0/24 ...)
      database -> 20, 21, 22 ... (10.10.20.0/24, 10.10.21.0/24 ...)
  EOT
  type        = number
  default     = 8

  validation {
    condition     = var.subnet_newbits >= 5 && var.subnet_newbits <= 10
    error_message = "subnet_newbits must be between 5 and 10."
  }
}

variable "nat_gateway_mode" {
  description = <<-EOT
    How private subnets reach the internet (for OS updates, AWS APIs, pulling images):
      "none"   - no NAT gateway, private subnets have no internet access (cheapest)
      "single" - one NAT gateway shared by all AZs (cheap, fine for dev)
      "per_az" - one NAT gateway in every AZ (survives an AZ failure, use for prod)
  EOT
  type        = string
  default     = "single"

  validation {
    condition     = contains(["none", "single", "per_az"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode must be one of: none, single, per_az."
  }
}

variable "enable_s3_gateway_endpoint" {
  description = "Create a free S3 gateway endpoint so private subnets reach S3 without going through the NAT gateway."
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "Record network traffic metadata (who talked to whom) into CloudWatch Logs. Useful for troubleshooting and audits."
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "How many days to keep VPC flow logs."
  type        = number
  default     = 30

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.flow_logs_retention_days)
    error_message = "flow_logs_retention_days must be a value CloudWatch accepts, e.g. 7, 14, 30, 90, 365."
  }
}

variable "public_subnet_tags" {
  description = "Extra tags for public subnets only (Project 2 uses this for Kubernetes load balancer tags)."
  type        = map(string)
  default     = {}
}

variable "private_subnet_tags" {
  description = "Extra tags for private subnets only (Project 2 uses this for Kubernetes load balancer tags)."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}