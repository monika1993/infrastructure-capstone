# -----------------------------------------------------------------------------
# variables.tf (module: ecs-fargate)
# The questions this module asks. One call = one app running as containers
# on Fargate (no servers to manage), behind a load balancer.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every name, e.g. 'retailco-ecs-dev'."
  type        = string
}

# ---- The container ----------------------------------------------------------

variable "container_name" {
  description = "Name of the app's container, e.g. 'web'. Also used in the service name."
  type        = string
  default     = "web"
}

variable "container_image" {
  description = "Image for the FIRST version only, e.g. 'public.ecr.aws/nginx/nginx:stable'. After that, releases (CodeDeploy) bring new images - Terraform does not."
  type        = string
}

variable "container_port" {
  description = "Port the app listens on inside the container."
  type        = number
  default     = 80
}

variable "cpu" {
  description = "CPU for one task in Fargate units: 256 = 0.25 vCPU, 512 = 0.5, 1024 = 1."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Memory for one task in MB. Must fit the CPU: 256 CPU -> 512-2048 MB."
  type        = number
  default     = 512
}

variable "cpu_architecture" {
  description = "X86_64 or ARM64. Must match how the image is built (GitHub runners build X86_64)."
  type        = string
  default     = "X86_64"

  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "cpu_architecture must be X86_64 or ARM64."
  }
}

variable "environment" {
  description = "Plain settings passed to the app, e.g. { DB_HOST = \"...\" }. NEVER put passwords here - use secrets."
  type        = map(string)
  default     = {}
}

variable "secrets" {
  description = "Secret settings: name -> where to read it, e.g. { DB_PASSWORD = \"<secret ARN>:password::\" }. ECS reads them when the task starts; they never appear in the task definition."
  type        = map(string)
  default     = {}
}

variable "secret_arns" {
  description = "ARNs of the Secrets Manager secrets above. The start-up role gets permission to read exactly these."
  type        = list(string)
  default     = []
}

# ---- Where it runs ----------------------------------------------------------

variable "subnet_ids" {
  description = "PRIVATE subnets for the tasks (from the vpc module). Tasks never get a public IP."
  type        = list(string)
}

variable "security_group_ids" {
  description = "Firewall(s) for the tasks - the 'app' security group."
  type        = list(string)
}

variable "target_group_arn" {
  description = "Load balancer target group the FIRST version joins (blue)."
  type        = string
}

# ---- How many -----------------------------------------------------------------

variable "desired_count" {
  description = "Tasks to start with. After that, autoscaling decides (between min and max)."
  type        = number
  default     = 2
}

variable "min_count" {
  description = "Never fewer tasks than this."
  type        = number
  default     = 2
}

variable "max_count" {
  description = "Never more tasks than this."
  type        = number
  default     = 4
}

variable "cpu_target_percent" {
  description = "Autoscaling keeps the average CPU of the tasks near this number."
  type        = number
  default     = 60
}

# ---- How releases work ------------------------------------------------------

variable "deployment_controller" {
  description = "CODE_DEPLOY = blue/green releases by CodeDeploy (Project 3). ECS = simple rolling releases. Cannot be changed later without replacing the service."
  type        = string
  default     = "CODE_DEPLOY"

  validation {
    condition     = contains(["CODE_DEPLOY", "ECS"], var.deployment_controller)
    error_message = "deployment_controller must be CODE_DEPLOY or ECS."
  }
}

variable "health_check_grace_seconds" {
  description = "Seconds a new task gets to start before load balancer health checks count."
  type        = number
  default     = 60
}

# ---- Logs, insight, debugging -----------------------------------------------

variable "kms_key_arn" {
  description = "Key that encrypts the app's log group and unlocks the secrets (from the kms module)."
  type        = string
  default     = null
}

variable "log_retention_days" {
  description = "Days to keep the app's logs."
  type        = number
  default     = 30
}

variable "container_insights" {
  description = "true = extra CPU/memory metrics per task in CloudWatch (costs a little). Usually on for prod."
  type        = bool
  default     = false
}

variable "enable_execute_command" {
  description = "true = allow 'aws ecs execute-command' (a shell inside a running container, through Session Manager). Handy in dev."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}