# -----------------------------------------------------------------------------
# locals.tf (root: 00-github-access)
# -----------------------------------------------------------------------------
locals {
  # e.g. "retailco-github" -> roles "retailco-github-plan" / "retailco-github-apply"
  name_prefix = "${var.client_name}-github"

  common_tags = merge(
    {
      Client    = var.client_name
      Project   = "github-access"
      Owner     = var.owner
      ManagedBy = "terraform"
    },
    var.additional_tags,
  )
}