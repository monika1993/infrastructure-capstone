# -----------------------------------------------------------------------------
# main.tf (module: github-oidc)
#
# Lets GitHub Actions log in to AWS WITHOUT any stored passwords or keys:
#
#   GitHub Actions run ──"I am repo X, branch/environment Y" (signed token)──►
#   AWS OIDC provider (trust connection) checks GitHub's signature ──►
#   AWS hands out a 1-hour login for the matching ROLE (badge)
#
#   OIDC provider ... "AWS trusts tokens signed by GitHub" (one per account)
#   PLAN role ....... read-only. Used on pull requests. Cannot change anything.
#   APPLY role ...... can change things. Only for jobs running in a GitHub
#                     Environment (dev / prod). Prod waits for a person to approve.
#   Extra roles ..... optional badges for other repos (Projects 2 and 3)
# -----------------------------------------------------------------------------

locals {
  github_oidc_url = "token.actions.githubusercontent.com"
  repo            = var.github_repository

  # The repo exactly as GitHub writes it in the ticket's "sub" line.
  # Usually the plain name; some organizations add ID numbers (owner@id/repo@id).
  repo_subject = coalesce(var.github_repository_subject, var.github_repository)

  # Who may wear the PLAN badge: pull requests + listed branches of OUR repo.
  plan_subjects = concat(
    ["repo:${local.repo_subject}:pull_request"],
    [for b in var.plan_branches : "repo:${local.repo_subject}:ref:refs/heads/${b}"],
  )

  # Who may wear the APPLY badge: only jobs inside the listed GitHub Environments.
  apply_subjects = [for e in var.deployment_environments : "repo:${local.repo_subject}:environment:${e}"]

  provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

# -----------------------------------------------------------------------------
# The trust connection (only ONE per AWS account is allowed)
# -----------------------------------------------------------------------------
resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url            = "https://${local.github_oidc_url}"
  client_id_list = ["sts.amazonaws.com"] # "this token is meant for AWS"
  tags           = merge(var.tags, { Name = "github-actions" })
}

# If it already exists (create_oidc_provider = false), just look it up.
data "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 0 : 1
  url   = "https://${local.github_oidc_url}"
}

# -----------------------------------------------------------------------------
# Trust rules - "who may wear this badge?"
# Both rules require: token signed by GitHub, meant for AWS, from OUR repo.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_url}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "${local.github_oidc_url}:sub"
      values   = local.plan_subjects
    }
  }
}

data "aws_iam_policy_document" "apply_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_url}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "${local.github_oidc_url}:sub"
      values   = local.apply_subjects
    }
  }
}

# -----------------------------------------------------------------------------
# PLAN role - look, don't touch
# -----------------------------------------------------------------------------
resource "aws_iam_role" "plan" {
  name                 = "${var.name_prefix}-plan"
  description          = "GitHub Actions: read-only, for terraform plan on pull requests (${local.repo})"
  assume_role_policy   = data.aws_iam_policy_document.plan_trust.json
  max_session_duration = var.max_session_duration
  tags                 = var.tags
}

resource "aws_iam_role_policy_attachment" "plan" {
  for_each = toset(var.plan_role_policy_arns)

  role       = aws_iam_role.plan.name
  policy_arn = each.value
}

# Plan must also read the state notebook and write the LOCK file next to it
# (Terraform locks the notebook even during plan). Only this client's folder.
data "aws_iam_policy_document" "plan_state" {
  statement {
    sid       = "ListStateFolder"
    actions   = ["s3:ListBucket"]
    resources = ["arn:aws:s3:::${var.state_bucket_name}"]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["${var.state_key_prefix}*"]
    }
  }

  statement {
    sid       = "ReadStateWriteLock"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["arn:aws:s3:::${var.state_bucket_name}/${var.state_key_prefix}*"]
  }
}

resource "aws_iam_role_policy" "plan_state" {
  name   = "terraform-state-access"
  role   = aws_iam_role.plan.id
  policy = data.aws_iam_policy_document.plan_state.json
}

# -----------------------------------------------------------------------------
# APPLY role - can build and change things (only from GitHub Environments)
# -----------------------------------------------------------------------------
resource "aws_iam_role" "apply" {
  name                 = "${var.name_prefix}-apply"
  description          = "GitHub Actions: terraform apply, only from GitHub Environments (${local.repo})"
  assume_role_policy   = data.aws_iam_policy_document.apply_trust.json
  max_session_duration = var.max_session_duration
  tags                 = var.tags
}

resource "aws_iam_role_policy_attachment" "apply" {
  # checkov:skip=CKV_AWS_274:The apply role builds everything; only main via the dev/prod environments can use it
  for_each = toset(var.apply_role_policy_arns)

  role       = aws_iam_role.apply.name
  policy_arn = each.value
}

# -----------------------------------------------------------------------------
# Extra roles for other repos (Projects 2 and 3) - none by default
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "additional_trust" {
  for_each = var.additional_roles

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_url}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "${local.github_oidc_url}:sub"
      values   = each.value.subjects
    }
  }
}

resource "aws_iam_role" "additional" {
  for_each = var.additional_roles

  name                 = "${var.name_prefix}-${each.key}"
  description          = "GitHub Actions: extra role '${each.key}'"
  assume_role_policy   = data.aws_iam_policy_document.additional_trust[each.key].json
  max_session_duration = var.max_session_duration
  tags                 = var.tags
}

locals {
  # Flatten {role = [policies]} into one entry per (role, policy) pair.
  additional_attachments = merge([
    for role_key, role in var.additional_roles : {
      for arn in role.policy_arns : "${role_key}|${arn}" => { role_key = role_key, policy_arn = arn }
    }
  ]...)
}

resource "aws_iam_role_policy_attachment" "additional" {
  for_each = local.additional_attachments

  role       = aws_iam_role.additional[each.value.role_key].name
  policy_arn = each.value.policy_arn
}