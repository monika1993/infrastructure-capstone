variable "name_prefix" {
  description = "Prefix for all resource names (e.g. infrastructure-capstone-dev)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the whole VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones to deploy into (at least 2 for HA). Must match the length of public_subnet_cidrs and private_subnet_cidrs."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "At least 2 availability zones are required for high availability."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (one per AZ). List length must equal availability_zones length."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]

  validation {
    condition     = length(var.public_subnet_cidrs) >= 2
    error_message = "Provide at least 2 public subnet CIDRs."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (one per AZ). List length must equal availability_zones length."
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.20.0/24"]

  validation {
    condition     = length(var.private_subnet_cidrs) >= 2
    error_message = "Provide at least 2 private subnet CIDRs."
  }
}

variable "single_nat_gateway" {
  description = "Use 1 shared NAT gateway (cheaper, good for dev). If false, 1 NAT per AZ (true HA, good for prod)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to every resource in this module"
  type        = map(string)
  default     = {}
}