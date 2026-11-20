# -----------------------------------------------------------------------------
# locals.tf (root)
# "locals" are values we calculate once and reuse, so names and tags are
# built the same way everywhere.
# -----------------------------------------------------------------------------
locals {
  # e.g. "retailco-webapp-dev" - used at the start of every resource name.
  name_prefix = "${var.client_name}-${var.project_name}-${var.environment}"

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