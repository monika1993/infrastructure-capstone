# Where Terraform keeps the state file for retailco / Project 3 / prod.
# Same bucket as Projects 1 and 2. Only the key (the file path inside the
# bucket) is different.
bucket       = "tfstate-639267898581-eu-west-2"
key          = "retailco/ecs/prod/terraform.tfstate"
region       = "eu-west-2"
encrypt      = true
use_lockfile = true # stops two people running apply at the same time