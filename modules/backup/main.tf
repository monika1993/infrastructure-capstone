# -----------------------------------------------------------------------------
# main.tf (module: backup)
#
# Daily backups with AWS Backup, in their own locked box:
#
#   Backup plan ........ WHEN (every day 03:00) and HOW LONG to keep (N days)
#   Backup selection ... WHAT to back up (e.g. the database)
#   Backup vault ....... WHERE backups live, encrypted with the client's key
#   Backup role ........ lets AWS Backup take and restore the backups
#
#   03:00 ──► AWS Backup ──► snapshot of the database ──► vault (kept N days)
#
# Why, when RDS already has automatic backups? One place and one rule for ALL
# backups (database today, more later), a separate vault with its own access
# rules, and reports/alerts for failed backup jobs in one console.
# -----------------------------------------------------------------------------

resource "aws_backup_vault" "this" {
  name          = "${var.name_prefix}-vault"
  kms_key_arn   = var.kms_key_arn
  force_destroy = var.force_destroy
  tags          = var.tags
}

# -----------------------------------------------------------------------------
# Role AWS Backup uses - AWS's standard permission sets for taking and
# restoring backups.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["backup.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = "${var.name_prefix}-backup"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_iam_role_policy_attachment" "restore" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForRestores"
}

# -----------------------------------------------------------------------------
# Plan: one daily rule.
# -----------------------------------------------------------------------------
resource "aws_backup_plan" "this" {
  name = "${var.name_prefix}-daily"

  rule {
    rule_name         = "daily"
    target_vault_name = aws_backup_vault.this.name
    schedule          = var.schedule
    start_window      = var.start_window_minutes
    completion_window = var.completion_window_minutes

    lifecycle {
      delete_after = var.retention_days
    }
  }

  tags = var.tags
}

# -----------------------------------------------------------------------------
# Selection: exactly the resources we were given.
# -----------------------------------------------------------------------------
resource "aws_backup_selection" "this" {
  name         = "${var.name_prefix}-resources"
  plan_id      = aws_backup_plan.this.id
  iam_role_arn = aws_iam_role.this.arn
  resources    = var.resource_arns

  depends_on = [aws_iam_role_policy_attachment.backup]
}