# -----------------------------------------------------------------------------
# locals.tf (root)
# Values we calculate once and reuse, so names and tags are built the same
# way everywhere.
# -----------------------------------------------------------------------------
locals {
  # e.g. "retailco-eks-dev" - used at the start of every resource name.
  name_prefix = "${var.client_name}-${var.project_name}-${var.environment}"

  # The EKS cluster gets the same name as the prefix (used from Step 4).
  cluster_name = local.name_prefix

  # Tags on every resource (applied through provider default_tags).
  common_tags = merge(
    {
      Client      = var.client_name
      Project     = var.project_name
      Environment = var.environment
      Owner       = var.owner
      ManagedBy   = "terraform"
    },
    var.additional_tags,
  )
}