# -----------------------------------------------------------------------------
# variables.tf (module: eks-addons)
# The questions this module asks. One call = the add-ons for one cluster.
# -----------------------------------------------------------------------------

variable "cluster_name" {
  description = "Name of the EKS cluster to install the add-ons into."
  type        = string
}

variable "kubernetes_version" {
  description = "The cluster's Kubernetes version, e.g. '1.37' (used to pick matching add-on versions)."
  type        = string
}

variable "region" {
  description = "AWS region of the cluster (told to the load balancer controller directly, because pods cannot read it from the node - IMDS hop limit 1)."
  type        = string
}

variable "vpc_id" {
  description = "VPC of the cluster (told to the load balancer controller directly, same reason as region)."
  type        = string
}

# ---- EKS managed add-ons -----------------------------------------------------

variable "managed_addons" {
  description = <<-EOT
    EKS managed add-ons to install, name -> settings. AWS installs and updates them.
    Leave version empty to use the newest version for this Kubernetes version.
    e.g. { vpc-cni = {}, coredns = {}, kube-proxy = {}, metrics-server = {} }
  EOT
  type = map(object({
    version                  = optional(string)
    configuration_values     = optional(string) # JSON settings for the add-on
    service_account_role_arn = optional(string) # IRSA role, if the add-on needs AWS access
  }))
  default = {
    vpc-cni    = {}
    coredns    = {}
    kube-proxy = {}
  }
}

# ---- AWS Load Balancer Controller (Helm chart) -------------------------------

variable "enable_load_balancer_controller" {
  description = "Install the AWS Load Balancer Controller (creates ALBs/NLBs for Kubernetes Ingress/Service objects)."
  type        = bool
  default     = true
}

variable "load_balancer_controller_chart_version" {
  description = "Helm chart version of the controller. Keep it in step with the IAM policy version in the irsa module (v3.7.0)."
  type        = string
  default     = "3.7.0"
}

variable "load_balancer_controller_role_arn" {
  description = "IRSA role for the controller (irsa module output role_arn)."
  type        = string
  default     = null

  validation {
    condition     = !var.enable_load_balancer_controller || var.load_balancer_controller_role_arn != null
    error_message = "load_balancer_controller_role_arn is required when enable_load_balancer_controller = true."
  }
}

variable "tags" {
  description = "Extra tags added to the AWS resources in this module."
  type        = map(string)
  default     = {}
}