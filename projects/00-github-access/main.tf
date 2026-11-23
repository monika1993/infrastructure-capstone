# -----------------------------------------------------------------------------
# main.tf (root: 00-github-access)
#
# GitHub's login to this AWS account - run ONCE per account, never destroyed
# with dev. Every project of this client (01, 02, 03) uses these roles.
# -----------------------------------------------------------------------------
module "github_oidc" {
  source = "../../modules/github-oidc"

  name_prefix               = local.name_prefix
  create_oidc_provider      = var.create_oidc_provider
  github_repository         = var.github_repository
  github_repository_subject = var.github_repository_subject
  deployment_environments   = var.deployment_environments
  apply_role_policy_arns    = var.apply_role_policy_arns
  additional_roles          = var.additional_roles

  # The plan role may use every notebook of this client: retailco/...
  state_bucket_name = var.state_bucket_name
  state_key_prefix  = "${var.client_name}/"
}