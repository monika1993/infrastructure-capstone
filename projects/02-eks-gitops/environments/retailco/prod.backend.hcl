# Where Terraform keeps the state file for retailco / Project 2 / prod.
# Same bucket as Project 1 (copy the bucket line from
# projects/01-three-tier-webapp/environments/retailco/prod.backend.hcl).
# Only the key (the file path inside the bucket) is different.
bucket       = "tfstate-639267898581-eu-west-2"
key          = "retailco/eks/prod/terraform.tfstate"
region       = "eu-west-2"
encrypt      = true
use_lockfile = true # stops two people running apply at the same time