# -----------------------------------------------------------------------------
# outputs.tf (module: eks-addons)
# -----------------------------------------------------------------------------

output "managed_addon_versions" {
  description = "Add-on name -> installed version, e.g. { coredns = \"v1.12.x-eksbuild.1\" }."
  value       = { for name, a in aws_eks_addon.this : name => a.addon_version }
}

output "load_balancer_controller_chart_version" {
  description = "Installed chart version of the AWS Load Balancer Controller (null if not installed)."
  value       = var.enable_load_balancer_controller ? helm_release.load_balancer_controller[0].version : null
}