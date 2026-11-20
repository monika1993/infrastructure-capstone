# -----------------------------------------------------------------------------
# variables.tf (module: ec2)
# The questions this module asks. One call = one group of identical web
# servers that look after themselves (Auto Scaling Group).
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every name, e.g. 'retailco-webapp-dev'."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets the servers run in - the PRIVATE subnets (one per AZ)."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "subnet_ids needs at least 2 subnets in different AZs."
  }
}

variable "security_group_ids" {
  description = "Security groups for the servers (the APP guard from the security-groups module)."
  type        = list(string)
}

variable "target_group_arns" {
  description = "Load balancer target group(s) the servers join automatically (from the alb module)."
  type        = list(string)
  default     = []
}

variable "instance_type" {
  description = "Server size, e.g. t3.micro (small, cheap) or t3.small. Must be an x86 (Intel/AMD) type to match the default image."
  type        = string
  default     = "t3.micro"
}

variable "ami_ssm_parameter" {
  description = "Where to look up the newest operating-system image. Default = latest Amazon Linux 2023 for x86 servers."
  type        = string
  default     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

variable "min_size" {
  description = "Fewest servers allowed. Use 2 or more so losing one AZ or one server keeps the site up."
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 1
    error_message = "min_size must be at least 1."
  }
}

variable "max_size" {
  description = "Most servers allowed when busy (auto scaling)."
  type        = number
  default     = 4
}

variable "desired_capacity" {
  description = "How many servers to start with. After that, auto scaling decides (between min and max)."
  type        = number
  default     = 2
}

variable "cpu_target_percent" {
  description = "Auto scaling keeps the average CPU near this value: busier -> add servers, quieter -> remove servers."
  type        = number
  default     = 60

  validation {
    condition     = var.cpu_target_percent > 0 && var.cpu_target_percent < 100
    error_message = "cpu_target_percent must be between 1 and 99."
  }
}

variable "root_volume_size_gb" {
  description = "Disk size of each server in GB."
  type        = number
  default     = 10
}

variable "health_check_grace_period" {
  description = "Seconds a new server gets to start up before failed health checks count against it."
  type        = number
  default     = 180
}

variable "enable_detailed_monitoring" {
  description = "true = CloudWatch metrics every 1 minute instead of 5 (small extra cost)."
  type        = bool
  default     = false
}

variable "app_port" {
  description = "Port the web server listens on (must match the load balancer target port)."
  type        = number
  default     = 80
}

variable "app_name" {
  description = "Name shown on the demo web page."
  type        = string
  default     = "webapp"
}

variable "environment" {
  description = "Environment shown on the demo web page, e.g. dev or prod."
  type        = string
  default     = ""
}

variable "db_host" {
  description = "Database address shown and checked on the demo web page (step 8). Empty = no database check."
  type        = string
  default     = ""
}

variable "db_port" {
  description = "Database port checked on the demo web page."
  type        = number
  default     = 5432
}

variable "additional_policies" {
  description = "Extra permissions for the servers, as { name = policy JSON }. Step 8 uses this to let servers read the database password."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags for the servers and their disks. Pass the project's common tags so every server shows client, environment and owner."
  type        = map(string)
  default     = {}
}