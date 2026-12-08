# -----------------------------------------------------------------------------
# main.tf (module: kms)
#
# Builds ONE customer-managed encryption key ("the client's own key"):
#
#   KMS key ......... the key itself (it never leaves AWS - you only ask AWS
#                     to lock/unlock data with it)
#   Key policy ...... the rules: who and which AWS services may use the key
#   Alias ........... a friendly name, e.g. "alias/retailco-webapp-dev"
#
# Later steps lock their data with this key: the database (step 8), its
# password in Secrets Manager (step 8) and the alert topic (step 4).
# -----------------------------------------------------------------------------

# Who am I and where am I? -> account ID and region, used in the rules below.
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region
}

# -----------------------------------------------------------------------------
# Key policy - the rules for using the key.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "key" {
  # checkov:skip=CKV_AWS_109:False alarm: in a KMS key policy, Resource "*" means only this key
  # checkov:skip=CKV_AWS_111:False alarm: in a KMS key policy, Resource "*" means only this key
  # checkov:skip=CKV_AWS_356:False alarm: in a KMS key policy, Resource "*" means only this key
  # Rule 1 (always): the AWS account itself is in charge of the key.
  # This lets normal IAM permissions decide which people/roles may use it.
  # WITHOUT this rule nobody could ever manage the key again - so never remove it.
  statement {
    sid       = "AccountAdministersKey"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"] # inside a key policy, "*" means "this key"

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.account_id}:root"]
    }
  }

  # Rule 2 (optional): CloudWatch Logs may encrypt log groups with this key,
  # but only log groups that belong to this account and region.
  dynamic "statement" {
    for_each = var.allow_cloudwatch_logs ? [1] : []
    content {
      sid    = "AllowCloudWatchLogs"
      effect = "Allow"
      actions = [
        "kms:Encrypt*",
        "kms:Decrypt*",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:Describe*",
      ]
      resources = ["*"]

      principals {
        type        = "Service"
        identifiers = ["logs.${local.region}.amazonaws.com"]
      }

      condition {
        test     = "ArnLike"
        variable = "kms:EncryptionContext:aws:logs:arn"
        values   = ["arn:aws:logs:${local.region}:${local.account_id}:log-group:*"]
      }
    }
  }

  # Rule 3 (optional): other AWS services we list may lock/unlock with the key.
  # e.g. CloudWatch alarms need this to send messages to an encrypted SNS topic.
  dynamic "statement" {
    for_each = length(var.service_principals) > 0 ? [1] : []
    content {
      sid       = "AllowListedAwsServices"
      effect    = "Allow"
      actions   = ["kms:Decrypt", "kms:GenerateDataKey*"]
      resources = ["*"]

      principals {
        type        = "Service"
        identifiers = var.service_principals
      }
    }
  }
}

# -----------------------------------------------------------------------------
# The key
# -----------------------------------------------------------------------------
resource "aws_kms_key" "this" {
  description             = var.description
  deletion_window_in_days = var.deletion_window_in_days
  enable_key_rotation     = var.enable_key_rotation
  policy                  = data.aws_iam_policy_document.key.json

  tags = merge(var.tags, { Name = var.name_prefix })
}

# -----------------------------------------------------------------------------
# Alias - a friendly name so people can find the key in the console.
# -----------------------------------------------------------------------------
resource "aws_kms_alias" "this" {
  name          = "alias/${var.name_prefix}"
  target_key_id = aws_kms_key.this.key_id
}