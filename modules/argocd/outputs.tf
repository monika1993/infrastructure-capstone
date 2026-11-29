# -----------------------------------------------------------------------------
# outputs.tf (module: argocd)
# -----------------------------------------------------------------------------

output "namespace" {
  description = "Namespace Argo CD runs in."
  value       = helm_release.argocd.namespace
}

output "argocd_chart_version" {
  description = "Installed argo-cd chart version."
  value       = helm_release.argocd.version
}

output "root_app_name" {
  description = "Name of the root Argo CD Application."
  value       = "apps"
}