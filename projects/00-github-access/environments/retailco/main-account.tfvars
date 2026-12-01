# -----------------------------------------------------------------------------
# retailco / main-account
# GitHub's login to the AWS account used for all retailco projects today.
# Another AWS account later? Add another pair, e.g. project2-account.tfvars
# + project2-account.backend.hcl, and run this folder again for that account.
# -----------------------------------------------------------------------------

client_name = "retailco"
aws_region  = "eu-west-2"
owner       = "platform-team"

# CHANGE: your repo exactly as in its web address, e.g. "monikarajoriya/Infrastructure-Capstone"
github_repository = "retailco-org/infrastructure-capstone"

# How GitHub writes this repo inside its login ticket. New Enterprise organizations
# add ID numbers (owner@id/name@id). Copy it from the ticket's "sub" line.
# Remove this line (or set null) if the ticket uses the plain name.
github_repository_subject = "retailco-org@359824323/infrastructure-capstone@1460131910"

# Only ONE GitHub trust connection is allowed per AWS account.
# Run the check in the step 10 instructions: if one already exists, set this to false.
create_oidc_provider = true

# GitHub Environments allowed to apply (prod gets a "required reviewer" in GitHub).
deployment_environments = ["dev", "prod"]

# CHANGE: the same bucket name as in your project's .backend.hcl files
state_bucket_name = "tfstate-639267898581-eu-west-2"

# -----------------------------------------------------------------------------
# Extra roles for other repos
# gitops-ecr-push: lets the gitops-apps repo (main branch only) push images
# to ECR. Role name: retailco-github-gitops-ecr-push
# -----------------------------------------------------------------------------
additional_roles = {
  gitops-ecr-push = {
    subjects = [
      # How GitHub writes this repo in its login ticket (with ID numbers)
      "repo:retailco-org@359824323/gitops-apps@1476600138:ref:refs/heads/main",
      # The plain form, kept as a backup
      "repo:retailco-org/gitops-apps:ref:refs/heads/main",
    ]
    policy_arns = ["arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"]
  }
}