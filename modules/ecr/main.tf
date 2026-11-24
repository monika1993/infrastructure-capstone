# -----------------------------------------------------------------------------
# main.tf (module: ecr)
#
# Builds private image stores (Amazon ECR repositories) - one per app:
#
#   Repository ....... the store for one app's container images,
#                      e.g. retailco-eks-dev/sample-app
#   Lifecycle policy . automatic tidy-up: delete untagged leftovers and keep
#                      only the newest N images (storage costs money)
#
# Who can push/pull is NOT set here:
#   - EKS nodes get read access through the node role (Step 5, eks module)
#   - the app's build pipeline gets push access through a GitHub role
#     (00-github-access, additional_roles)
# -----------------------------------------------------------------------------

resource "aws_ecr_repository" "this" {
  for_each = toset(var.repository_names)

  name                 = "${var.name_prefix}/${each.key}"
  image_tag_mutability = var.image_tag_mutability
  force_delete         = var.force_delete

  # Check each new image for known security holes.
  image_scanning_configuration {
    scan_on_push = var.scan_on_push
  }

  # Encrypt stored images. With our own KMS key if one is given.
  # (Changing this later REPLACES the repository - decide at the start.)
  encryption_configuration {
    encryption_type = var.kms_key_arn == null ? "AES256" : "KMS"
    kms_key         = var.kms_key_arn
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}/${each.key}" })
}

# -----------------------------------------------------------------------------
# Tidy-up rules (run by AWS automatically, about once a day).
# Rule 1: images with no tag, older than N days -> delete.
# Rule 2: keep only the newest N images of any kind -> delete the rest.
# The "any" rule must have the highest priority number (it is checked last).
# -----------------------------------------------------------------------------
resource "aws_ecr_lifecycle_policy" "this" {
  for_each = aws_ecr_repository.this

  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Delete untagged images after ${var.untagged_image_expiry_days} days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = var.untagged_image_expiry_days
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep only the newest ${var.max_image_count} images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.max_image_count
        }
        action = { type = "expire" }
      },
    ]
  })
}