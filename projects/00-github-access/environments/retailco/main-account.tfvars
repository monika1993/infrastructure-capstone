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

# Only ONE GitHub trust connection is allowed per AWS account.
# Run the check in the step 10 instructions: if one already exists, set this to false.
create_oidc_provider = true

# GitHub Environments allowed to apply (prod gets a "required reviewer" in GitHub).
deployment_environments = ["dev", "prod"]

# CHANGE: the same bucket name as in your project's .backend.hcl files
state_bucket_name = "tfstate-639267898581-eu-west-2"