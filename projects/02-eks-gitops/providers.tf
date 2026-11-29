# -----------------------------------------------------------------------------
# providers.tf (root)
# Configures the AWS provider: which region to build in, and tags that are
# stamped on EVERY resource automatically.
#
# Credentials are NOT written here. Locally they come from your AWS CLI
# login. In GitHub Actions they come from the OIDC role.
#
# In Step 6 we add a second block here for "helm". It can only be set up once
# the cluster exists, because it needs the cluster's address to connect to.
# -----------------------------------------------------------------------------
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

# -----------------------------------------------------------------------------
# Step 7: the helm provider - installs charts INTO the cluster.
# It connects to the cluster built in Step 5:
#   host ............ the cluster's API address
#   certificate ..... so we trust that the address is really our cluster
#   exec ............ log in by running "aws eks get-token" with whatever AWS
#                     login is active (your laptop, or the pipeline's role).
#                     That login must have an access entry (eks tfvars).
# -----------------------------------------------------------------------------
provider "helm" {
  kubernetes = {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.aws_region]
    }
  }
}