# -----------------------------------------------------------------------------
# variables.tf (root) - Project 2: EKS + GitOps
# Every value that changes between clients or environments is declared here.
# The actual values live in environments/<client>/<env>.tfvars.
# This file grows a little at each step.
# -----------------------------------------------------------------------------

# ---- Who and where ----------------------------------------------------------

variable "client_name" {
  description = "Short client name, lowercase, used in resource names. e.g. 'retailco'."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,14}$", var.client_name))
    error_message = "client_name must be 2-15 chars, lowercase letters, numbers or hyphens, starting with a letter."
  }
}

variable "project_name" {
  description = "Short project name, lowercase, used in resource names. e.g. 'eks'."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,14}$", var.project_name))
    error_message = "project_name must be 2-15 chars, lowercase letters, numbers or hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Environment name: dev, staging or prod."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "aws_region" {
  description = "AWS region to build in, e.g. 'eu-west-2' (London)."
  type        = string
}

variable "owner" {
  description = "Team or person responsible, added as a tag. e.g. 'platform-team'."
  type        = string
}

variable "additional_tags" {
  description = "Any extra tags to put on every resource, e.g. { CostCentre = \"1234\" }."
  type        = map(string)
  default     = {}
}

# ---- Network (passed to the vpc module) -------------------------------------

variable "vpc_cidr" {
  description = "IP range for the VPC. Must not overlap Project 1, e.g. dev 10.30.0.0/16, prod 10.40.0.0/16."
  type        = string
}

variable "az_count" {
  description = "Number of Availability Zones to use (EKS needs at least 2)."
  type        = number
  default     = 2
}

variable "subnet_newbits" {
  description = "Subnet size. 8 = /24 (251 IPs per subnet), 6 = /22 (1019 IPs). In EKS every pod takes an IP, so bigger clusters need bigger subnets."
  type        = number
  default     = 8
}

variable "nat_gateway_mode" {
  description = "none, single (dev) or per_az (prod). Nodes need NAT to download container images."
  type        = string
  default     = "single"
}

variable "enable_flow_logs" {
  description = "Turn VPC flow logs on or off."
  type        = bool
  default     = true
}

variable "flow_logs_retention_days" {
  description = "Days to keep VPC flow logs."
  type        = number
  default     = 30
}

# ---- Encryption (passed to the kms module) ----------------------------------

variable "kms_deletion_window_days" {
  description = "Days AWS waits before really deleting the key after destroy (7-30). Short for dev, long for prod."
  type        = number
  default     = 30
}

# ---- Container images (passed to the ecr module) ----------------------------

variable "ecr_repository_names" {
  description = "One image store per app, e.g. [\"sample-app\"]."
  type        = list(string)
  default     = ["sample-app"]
}

variable "ecr_force_delete" {
  description = "true = destroy also deletes stores that still have images (dev). false = destroy stops if images exist (prod safety)."
  type        = bool
  default     = false
}

variable "ecr_max_image_count" {
  description = "Keep only the newest N images per app."
  type        = number
  default     = 30
}