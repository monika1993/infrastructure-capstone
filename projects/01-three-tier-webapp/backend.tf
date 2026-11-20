# -----------------------------------------------------------------------------
# backend.tf (root)
# Where Terraform stores its "state" file (its memory of what it built).
#
# The block is intentionally EMPTY. The real values (bucket, key, region) come
# from a small file per client + environment, e.g.:
#
#   terraform init -reconfigure -backend-config=environments/retailco/dev.backend.hcl
#
# That way dev and prod (and every client) have their OWN separate state file,
# and running prod can never overwrite dev by accident.
# -----------------------------------------------------------------------------
terraform {
  backend "s3" {}
}