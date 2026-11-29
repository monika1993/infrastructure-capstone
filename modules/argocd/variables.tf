# -----------------------------------------------------------------------------
# variables.tf (module: argocd)
# The questions this module asks. One call = Argo CD in one cluster, watching
# one Git repo folder.
# -----------------------------------------------------------------------------

variable "cluster_name" {
  description = "Name of the EKS cluster (used by the clean-up step at destroy time)."
  type        = string
}

variable "region" {
  description = "AWS region of the cluster."
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace for Argo CD."
  type        = string
  default     = "argocd"
}

variable "argocd_chart_version" {
  description = "Version of the argo-cd Helm chart (https://argoproj.github.io/argo-helm)."
  type        = string
  default     = "10.20.0"
}

variable "argocd_apps_chart_version" {
  description = "Version of the argocd-apps Helm chart (creates the root Application)."
  type        = string
  default     = "2.0.10"
}

# ---- The Git repo Argo CD watches (the "GitOps repo") ------------------------

variable "repo_name" {
  description = "Short name for the repo inside Argo CD, e.g. 'gitops-apps'."
  type        = string
  default     = "gitops-apps"
}

variable "repo_url" {
  description = "SSH address of the GitOps repo, e.g. 'git@github.com:retailco-org/gitops-apps.git'."
  type        = string

  validation {
    condition     = startswith(var.repo_url, "git@")
    error_message = "repo_url must be an SSH address starting with git@ (the deploy key works over SSH)."
  }
}

variable "repo_ssh_key_parameter" {
  description = "Name of the SSM Parameter Store SecureString holding the repo's read-only deploy key (private part). Created once by hand, never in Git."
  type        = string
}

variable "target_revision" {
  description = "Branch (or tag) Argo CD follows, e.g. 'main'."
  type        = string
  default     = "main"
}

variable "apps_path" {
  description = "Folder in the repo with this environment's apps, e.g. 'environments/dev'. Everything under it is deployed."
  type        = string
}