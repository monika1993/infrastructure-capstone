# -----------------------------------------------------------------------------
# main.tf (module: rds)
#
# Builds the data tier:
#
#   App servers ──(port 5432, DB guard)──► PostgreSQL database (database subnets)
#                                                │
#                                                └─ admin password: created by AWS,
#                                                   stored in Secrets Manager,
#                                                   locked with our KMS key,
#                                                   changed automatically every 7 days
#
#   DB subnet group .... which subnets (AZs) the database may live in
#   Parameter group .... database settings - here: only encrypted (SSL) connections
#   DB instance ........ the database itself: encrypted disk, backups, private
# -----------------------------------------------------------------------------

data "aws_region" "current" {}

locals {
  # "17" -> parameter group family "postgres17"
  family = "postgres${var.engine_version}"
}

# -----------------------------------------------------------------------------
# Subnet group - "the database may only live in THESE subnets"
# -----------------------------------------------------------------------------
resource "aws_db_subnet_group" "this" {
  name        = "${var.name_prefix}-db-subnets"
  description = "Database subnets for ${var.name_prefix}"
  subnet_ids  = var.subnet_ids
  tags        = merge(var.tags, { Name = "${var.name_prefix}-db-subnets" })
}

# -----------------------------------------------------------------------------
# Parameter group - database settings
# -----------------------------------------------------------------------------
resource "aws_db_parameter_group" "this" {
  name        = "${var.name_prefix}-${local.family}"
  family      = local.family
  description = "Settings for ${var.name_prefix} PostgreSQL"

  # Refuse any connection that is not encrypted (SSL/TLS).
  # apply_method "pending-reboot": this is how AWS stores this setting, so
  # writing the same here stops Terraform showing "1 to change" every time.
  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-${local.family}" })

  lifecycle {
    # If settings ever need a NEW group, build it before removing the old one.
    create_before_destroy = true
  }
}

# -----------------------------------------------------------------------------
# The database
# -----------------------------------------------------------------------------
resource "aws_db_instance" "this" {
  # checkov:skip=CKV_AWS_157:Dev uses one database to save money; prod.tfvars sets db_multi_az = true
  # checkov:skip=CKV_AWS_293:Dev must be destroyable; prod.tfvars sets db_deletion_protection = true
  # checkov:skip=CKV_AWS_118:Enhanced monitoring costs money; basic CloudWatch metrics and alarms are on
  # checkov:skip=CKV_AWS_129:Exporting database logs to CloudWatch costs money; not needed for this project
  # checkov:skip=CKV_AWS_353:Performance Insights not needed for this small learning database
  identifier     = "${var.name_prefix}-db"
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  db_name  = var.db_name
  username = var.master_username
  port     = var.port

  # THE PASSWORD: AWS creates a strong random password, stores it in
  # Secrets Manager (locked with our KMS key) and changes it automatically.
  # Nobody types it, nobody shares it in chat, it is never in our code.
  manage_master_user_password   = true
  master_user_secret_kms_key_id = var.kms_key_arn

  # Disk: modern gp3, encrypted with our key, can grow by itself if allowed.
  allocated_storage     = var.allocated_storage_gb
  max_allocated_storage = var.max_allocated_storage_gb > 0 ? var.max_allocated_storage_gb : null
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id            = var.kms_key_arn

  # Network: only in the database subnets, only the DB guard, never public.
  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = var.security_group_ids
  publicly_accessible    = false

  # Login: besides the password, also allow short-lived AWS (IAM) login tokens.
  # Free, and the password login keeps working (the app still uses the
  # Secrets Manager password). Security scan: Checkov CKV_AWS_161.
  iam_database_authentication_enabled = true

  # Resilience: standby copy in another AZ (prod), daily backups.
  multi_az                = var.multi_az
  backup_retention_period = var.backup_retention_days
  copy_tags_to_snapshot   = true

  parameter_group_name       = aws_db_parameter_group.this.name
  auto_minor_version_upgrade = true # security patches applied automatically
  apply_immediately          = var.apply_immediately

  # Safety when destroying.
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name_prefix}-db-final"

  tags = merge(var.tags, { Name = "${var.name_prefix}-db" })
}

# -----------------------------------------------------------------------------
# A ready-made permission for the app servers: "may read the database
# password secret" (and unlock it with our key, but only through
# Secrets Manager). The ec2 module attaches this to the servers' role.
# -----------------------------------------------------------------------------
data "aws_iam_policy_document" "read_secret" {
  statement {
    sid       = "ReadDatabaseSecret"
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [aws_db_instance.this.master_user_secret[0].secret_arn]
  }

  dynamic "statement" {
    for_each = var.kms_key_arn == null ? [] : [1]
    content {
      sid       = "DecryptSecretViaSecretsManager"
      actions   = ["kms:Decrypt"]
      resources = [var.kms_key_arn]

      condition {
        test     = "StringEquals"
        variable = "kms:ViaService"
        values   = ["secretsmanager.${data.aws_region.current.region}.amazonaws.com"]
      }
    }
  }
}