# -----------------------------------------------------------------------------
# backend.tf (root: 00-github-access)
# Where this folder keeps its OWN notebook (state) - separate from the
# projects, so destroying dev never touches the GitHub login.
# Values come from environments/<client>/<account>.backend.hcl:
#
#   terraform init -reconfigure -backend-config=environments/retailco/main-account.backend.hcl
# -----------------------------------------------------------------------------
terraform {
  backend "s3" {}
}