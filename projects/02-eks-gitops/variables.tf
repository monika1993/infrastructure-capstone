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

# ---- Kubernetes cluster (passed to the eks module) --------------------------

variable "kubernetes_version" {
  description = "Kubernetes version, e.g. '1.37'. Pick the newest one in STANDARD support."
  type        = string
}

variable "eks_endpoint_public_access" {
  description = "Can the cluster API be reached from the internet (your laptop, GitHub runners)?"
  type        = bool
  default     = true
}

variable "eks_public_access_cidrs" {
  description = "Internet IP ranges allowed to reach the cluster API."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "eks_log_types" {
  description = "Control plane logs to keep: api, audit, authenticator, controllerManager, scheduler."
  type        = list(string)
  default     = ["api", "audit", "authenticator"]
}

variable "eks_log_retention_days" {
  description = "Days to keep the control plane logs."
  type        = number
  default     = 30
}

variable "eks_node_instance_types" {
  description = "Server sizes for the worker nodes."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "eks_node_capacity_type" {
  description = "ON_DEMAND or SPOT (cheaper, can be taken back by AWS)."
  type        = string
  default     = "ON_DEMAND"
}

variable "eks_node_desired_size" {
  description = "How many worker nodes normally."
  type        = number
  default     = 2
}

variable "eks_node_min_size" {
  description = "Never fewer worker nodes than this."
  type        = number
  default     = 2
}

variable "eks_node_max_size" {
  description = "Never more worker nodes than this."
  type        = number
  default     = 3
}

variable "eks_node_disk_size_gb" {
  description = "Disk size of each worker node in GB."
  type        = number
  default     = 30
}

variable "eks_admin_principal_arns" {
  description = "IAM roles/users with FULL admin in the cluster: the pipeline's apply role and your own login."
  type        = list(string)
  default     = []
}

variable "eks_viewer_principal_arns" {
  description = "IAM roles/users that may only LOOK in the cluster: the pipeline's plan role."
  type        = list(string)
  default     = []
}
# ---- App permissions (IRSA) and add-ons -------------------------------------

variable "enable_load_balancer_controller" {
  description = "Install the AWS Load Balancer Controller (Step 7). This step creates its IRSA role."
  type        = bool
  default     = true
}

variable "eks_managed_addons" {
  description = "EKS managed add-ons, name -> settings (all optional). Empty version = newest for the cluster's Kubernetes version."
  type = map(object({
    version                  = optional(string)
    configuration_values     = optional(string)
    service_account_role_arn = optional(string)
  }))
  default = {
    vpc-cni        = {}
    coredns        = {}
    kube-proxy     = {}
    metrics-server = {}
  }
}

# ---- GitOps (passed to the argocd module) -----------------------------------

variable "gitops_repo_url" {
  description = "SSH address of the GitOps repo Argo CD watches, e.g. git@github.com:retailco-org/gitops-apps.git."
  type        = string
}

variable "gitops_repo_revision" {
  description = "Branch Argo CD follows."
  type        = string
  default     = "main"
}

variable "gitops_apps_path" {
  description = "Folder in the GitOps repo for this environment, e.g. environments/dev."
  type        = string
}

variable "gitops_repo_ssh_key_parameter" {
  description = "SSM Parameter Store SecureString with the repo's read-only deploy key (created once by hand)."
  type        = string
}