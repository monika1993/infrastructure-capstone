# -----------------------------------------------------------------------------
# variables.tf (module: eks)
# The questions this module asks. One call of this module = one cluster with
# one group of worker servers (nodes).
# -----------------------------------------------------------------------------

# ---- The cluster -------------------------------------------------------------

variable "cluster_name" {
  description = "Name of the cluster, e.g. 'retailco-eks-dev'. Also used at the start of every other name in this module."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version, e.g. '1.37'. Use a version in STANDARD support (older ones cost 6x more)."
  type        = string

  validation {
    condition     = can(regex("^1\\.[0-9]+$", var.kubernetes_version))
    error_message = "kubernetes_version must look like 1.37 (no patch number)."
  }
}

variable "subnet_ids" {
  description = "PRIVATE subnets (at least 2 AZs). The control plane's network cards and the nodes go here."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "EKS needs subnets in at least 2 Availability Zones."
  }
}

variable "endpoint_public_access" {
  description = "Can the cluster's API (what kubectl talks to) be reached from the internet? Needed for your laptop and GitHub's runners."
  type        = bool
  default     = true
}

variable "public_access_cidrs" {
  description = "Which internet IP ranges may reach the API. 0.0.0.0/0 = anyone (still needs a valid AWS login). Narrow this for real clients."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "enabled_log_types" {
  description = "Control plane logs to send to CloudWatch: api, audit, authenticator, controllerManager, scheduler."
  type        = list(string)
  default     = ["api", "audit", "authenticator"]

  validation {
    condition     = alltrue([for t in var.enabled_log_types : contains(["api", "audit", "authenticator", "controllerManager", "scheduler"], t)])
    error_message = "enabled_log_types can only contain: api, audit, authenticator, controllerManager, scheduler."
  }
}

variable "log_retention_days" {
  description = "Days to keep the control plane logs."
  type        = number
  default     = 30
}

# ---- Encryption --------------------------------------------------------------

variable "enable_secrets_encryption" {
  description = "Encrypt Kubernetes secrets with our own KMS key (kms_key_arn). A plain true/false so Terraform knows it at plan time."
  type        = bool
  default     = true
}

variable "kms_key_arn" {
  description = "Our KMS key: encrypts Kubernetes secrets and the cluster's log group."
  type        = string
  default     = null
}

variable "enable_irsa" {
  description = "Create the trust link (OIDC provider) that lets Kubernetes apps get their own AWS permissions (used by the irsa module)."
  type        = bool
  default     = true
}

# ---- The nodes (worker servers) ---------------------------------------------

variable "node_instance_types" {
  description = "Server sizes for the nodes, e.g. [\"t3.medium\"]. More than one helps SPOT find spare capacity."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND (normal price, never taken away) or SPOT (up to ~70% cheaper, AWS can take it back with 2 minutes notice)."
  type        = string
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.node_capacity_type)
    error_message = "node_capacity_type must be ON_DEMAND or SPOT."
  }
}

variable "node_ami_type" {
  description = "Operating system image for the nodes. AL2023_x86_64_STANDARD = Amazon Linux 2023 (the current default)."
  type        = string
  default     = "AL2023_x86_64_STANDARD"
}

variable "node_desired_size" {
  description = "How many nodes to run normally."
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Never fewer than this many nodes."
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Never more than this many nodes."
  type        = number
  default     = 3
}

variable "node_disk_size_gb" {
  description = "Disk size of each node in GB (container images are stored here)."
  type        = number
  default     = 30
}

variable "node_labels" {
  description = "Kubernetes labels put on every node, e.g. { workload = \"general\" }."
  type        = map(string)
  default     = {}
}

# ---- Who may use the cluster (access entries) --------------------------------

variable "admin_principal_arns" {
  description = "IAM users/roles that get FULL admin inside the cluster, e.g. the pipeline's apply role and your own login."
  type        = list(string)
  default     = []
}

variable "viewer_principal_arns" {
  description = "IAM users/roles that may only LOOK inside the cluster (including secrets), e.g. the pipeline's plan role."
  type        = list(string)
  default     = []

  validation {
    condition     = length(setintersection(var.viewer_principal_arns, var.admin_principal_arns)) == 0
    error_message = "A principal cannot be in both admin_principal_arns and viewer_principal_arns."
  }
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}