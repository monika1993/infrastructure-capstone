# -----------------------------------------------------------------------------
# main.tf (module: s3)
#
# Builds ONE secure S3 bucket with safe settings switched on:
#
#   Bucket ............... the storage box itself
#   Ownership controls ... "the bucket owner owns every file" (old-style ACLs off)
#   Public access block .. nothing in this bucket can ever be made public
#   Versioning ........... keeps old copies of files (undo button)
#   Encryption ........... every file is locked (encrypted) when saved
#   Lifecycle rules ...... automatic clean-up of old files (saves money)
#   Bucket policy ........ the rules: HTTPS only, plus who else may write here
# -----------------------------------------------------------------------------

# Who am I? -> gives us the AWS account ID, used to make the name unique.
data "aws_caller_identity" "current" {}

locals {
  # Bucket names must be unique across ALL of AWS worldwide, so we add the
  # account ID. e.g. "retailco-webapp-dev-logs-123456789012"
  bucket_name = "${var.name_prefix}-${var.bucket_purpose}-${data.aws_caller_identity.current.account_id}"
}

# -----------------------------------------------------------------------------
# The bucket
# -----------------------------------------------------------------------------
resource "aws_s3_bucket" "this" {
  # checkov:skip=CKV_AWS_18:Our buckets hold logs; access logs of a log bucket add cost and no value here
  # checkov:skip=CKV_AWS_144:Cross-region copies cost money; not needed for logs in this project
  # checkov:skip=CKV2_AWS_62:No process reacts to new files, so no event notifications are needed
  bucket        = local.bucket_name
  force_destroy = var.force_destroy

  tags = merge(var.tags, { Name = local.bucket_name, Purpose = var.bucket_purpose })

  lifecycle {
    # S3 bucket names can be at most 63 characters.
    precondition {
      condition     = length(local.bucket_name) <= 63
      error_message = "The bucket name is longer than 63 characters. Use a shorter client_name, project_name or bucket_purpose."
    }
  }
}

# "The bucket owner owns every file" - switches off old-style ACL permissions,
# so access is controlled ONLY by policies (simpler and safer).
resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Nothing in this bucket can ever be made public, even by mistake.
resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Keep old copies of files (an "undo" button for overwritten/deleted files).
resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status = var.versioning_enabled ? "Enabled" : "Suspended"
  }
}

# Lock (encrypt) every file when it is saved.
# No key given -> S3's own encryption (AES256). Key given -> our KMS key.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.kms_key_arn == null ? "AES256" : "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = true # fewer KMS calls = lower cost
  }
}

# -----------------------------------------------------------------------------
# Lifecycle rules - automatic tidying up so the bucket does not grow forever.
# "dynamic" blocks below are only added when their setting is switched on.
# -----------------------------------------------------------------------------
resource "aws_s3_bucket_lifecycle_configuration" "this" {
  # checkov:skip=CKV_AWS_300:False alarm: rule abort-incomplete-uploads exists; the dynamic rules confuse Checkov
  bucket = aws_s3_bucket.this.id

  # Always on: clean up half-finished uploads after 7 days.
  rule {
    id     = "abort-incomplete-uploads"
    status = "Enabled"

    filter {
      prefix = "" # "" = applies to every file in the bucket
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  # Only if versioning is on: delete OLD copies after N days.
  dynamic "rule" {
    for_each = var.versioning_enabled ? [1] : []
    content {
      id     = "expire-old-versions"
      status = "Enabled"

      filter {
        prefix = ""
      }

      noncurrent_version_expiration {
        noncurrent_days = var.noncurrent_versions_expire_after_days
      }
    }
  }

  # Only if expire_objects_after_days > 0: delete files after N days.
  dynamic "rule" {
    for_each = var.expire_objects_after_days > 0 ? [1] : []
    content {
      id     = "expire-objects"
      status = "Enabled"

      filter {
        prefix = ""
      }

      expiration {
        days = var.expire_objects_after_days
      }
    }
  }

  # Versioning must be set up first, otherwise AWS can reject the rules.
  depends_on = [aws_s3_bucket_versioning.this]
}

# -----------------------------------------------------------------------------
# Bucket policy - the rules for who may do what.
# -----------------------------------------------------------------------------

# The AWS account that runs load balancers in this region (only looked up if
# allow_alb_log_delivery = true). AWS publishes one per region.
data "aws_elb_service_account" "this" {
  count = var.allow_alb_log_delivery ? 1 : 0
}

data "aws_iam_policy_document" "this" {
  # Merge in any extra policy the caller passed (null = nothing extra).
  source_policy_documents = var.extra_policy_json == null ? [] : [var.extra_policy_json]

  # Rule 1 (always): refuse any request that is not over HTTPS.
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.this.arn,
      "${aws_s3_bucket.this.arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  # Rule 2 (optional): let the load balancer service write access logs,
  # only into this account's folder of the bucket.
  dynamic "statement" {
    for_each = var.allow_alb_log_delivery ? [1] : []
    content {
      sid       = "AllowAlbAccessLogs"
      effect    = "Allow"
      actions   = ["s3:PutObject"]
      resources = ["${aws_s3_bucket.this.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"]

      principals {
        type        = "AWS"
        identifiers = [data.aws_elb_service_account.this[0].arn]
      }
    }
  }

  # Rule 3 (optional, Project 3): let CloudTrail check the bucket ...
  dynamic "statement" {
    for_each = var.allow_cloudtrail_delivery ? [1] : []
    content {
      sid       = "AllowCloudTrailAclCheck"
      effect    = "Allow"
      actions   = ["s3:GetBucketAcl"]
      resources = [aws_s3_bucket.this.arn]

      principals {
        type        = "Service"
        identifiers = ["cloudtrail.amazonaws.com"]
      }

      condition {
        test     = "StringEquals"
        variable = "aws:SourceAccount"
        values   = [data.aws_caller_identity.current.account_id]
      }
    }
  }

  # ... and write its log files, only into this account's folder, only for
  # trails of THIS account.
  dynamic "statement" {
    for_each = var.allow_cloudtrail_delivery ? [1] : []
    content {
      sid       = "AllowCloudTrailWrite"
      effect    = "Allow"
      actions   = ["s3:PutObject"]
      resources = ["${aws_s3_bucket.this.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"]

      principals {
        type        = "Service"
        identifiers = ["cloudtrail.amazonaws.com"]
      }

      condition {
        test     = "StringEquals"
        variable = "s3:x-amz-acl"
        values   = ["bucket-owner-full-control"]
      }

      condition {
        test     = "StringEquals"
        variable = "aws:SourceAccount"
        values   = [data.aws_caller_identity.current.account_id]
      }
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  bucket = aws_s3_bucket.this.id
  policy = data.aws_iam_policy_document.this.json

  # Apply the public-access block first, so the policy is checked against it.
  depends_on = [aws_s3_bucket_public_access_block.this]
}