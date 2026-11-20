# -----------------------------------------------------------------------------
# main.tf (module: alerts)
#
# Builds ONE alert "mailbox" and the email list behind it:
#
#   CloudWatch alarm ──► SNS topic (the mailbox) ──► email ──► the team
#
#   SNS topic ........... receives alarm messages; locked with our KMS key
#   Topic policy ........ the rules: who may send messages into the topic
#   Email subscriptions . one per person; each must click "Confirm" in the
#                         first email AWS sends, or they get nothing
# -----------------------------------------------------------------------------

# Who am I? -> the account ID, used in the rules below.
data "aws_caller_identity" "current" {}

# -----------------------------------------------------------------------------
# The topic (mailbox)
# -----------------------------------------------------------------------------
resource "aws_sns_topic" "this" {
  name              = "${var.name_prefix}-alerts"
  kms_master_key_id = var.kms_key_arn # null = not encrypted

  tags = merge(var.tags, { Name = "${var.name_prefix}-alerts" })
}

# -----------------------------------------------------------------------------
# Topic policy - who may do what with the topic.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "topic" {
  # Rule 1 (always): this AWS account manages the topic (the normal default).
  statement {
    sid    = "AccountManagesTopic"
    effect = "Allow"
    actions = [
      "SNS:GetTopicAttributes",
      "SNS:SetTopicAttributes",
      "SNS:AddPermission",
      "SNS:RemovePermission",
      "SNS:DeleteTopic",
      "SNS:Subscribe",
      "SNS:ListSubscriptionsByTopic",
      "SNS:Publish",
    ]
    resources = [aws_sns_topic.this.arn]

    principals {
      type        = "AWS"
      identifiers = ["*"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceOwner"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }

  # Rule 2 (if any listed): AWS services such as CloudWatch alarms may send
  # messages - but only on behalf of THIS account (stops other accounts'
  # alarms from using our topic).
  dynamic "statement" {
    for_each = length(var.publisher_services) > 0 ? [1] : []
    content {
      sid       = "AllowAwsServicesToPublish"
      effect    = "Allow"
      actions   = ["SNS:Publish"]
      resources = [aws_sns_topic.this.arn]

      principals {
        type        = "Service"
        identifiers = var.publisher_services
      }

      condition {
        test     = "StringEquals"
        variable = "aws:SourceAccount"
        values   = [data.aws_caller_identity.current.account_id]
      }
    }
  }

  # Rule 3 (always): refuse any message that is not sent over HTTPS.
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["SNS:Publish"]
    resources = [aws_sns_topic.this.arn]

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
}

resource "aws_sns_topic_policy" "this" {
  arn    = aws_sns_topic.this.arn
  policy = data.aws_iam_policy_document.topic.json
}

# -----------------------------------------------------------------------------
# Email subscriptions - one per address. "for_each" makes one copy per email.
# -----------------------------------------------------------------------------
resource "aws_sns_topic_subscription" "email" {
  for_each = toset(var.email_addresses)

  topic_arn = aws_sns_topic.this.arn
  protocol  = "email"
  endpoint  = each.value
}