# Where Terraform keeps the state file for retailco / dev.
# Replace the bucket name with the one printed by scripts/bootstrap-state-bucket.sh
bucket       = "tfstate-639267898581-eu-west-2"
key          = "retailco/webapp/dev/terraform.tfstate"
region       = "eu-west-2"
encrypt      = true
use_lockfile = true # stops two people running apply at the same time